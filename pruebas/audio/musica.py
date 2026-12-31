#!/usr/bin/env python3
"""Música original del juego. Uso: musica.py [neon desierto taller piedra valle]"""
import sys
from sinte import *

def bateria(P,t0,bar,s16,pat,vel):
    """pat = {'b': 'x...x...', …} por compás de 16"""
    for k,f in pat.items():
        for i,ch in enumerate(f):
            if ch=='.' : continue
            v={'x':1.,'o':.72,'-':.45,"'":.25}[ch]*(1+.05*RG.standard_normal()); t=t0+i*s16
            {'b':lambda:P['b'].pon(bombo(),t,v*.95),'c':lambda:P['c'].pon(caja(),t,v*.8),'g':lambda:P['c'].pon(caja(1),t,v*.35),'h':lambda:P['h'].pon(charles(),t,v*.42,.3),'a':lambda:P['h'].pon(charles(1),t,v*.4,.3),'r':lambda:P['h'].pon(ride(),t,v*.6,-.35),
             'p':lambda:P['h'].pon(plato(1),t,v*.62,.2),'t':lambda:P['c'].pon(tom(165),t,v*.7,-.4),'u':lambda:P['c'].pon(tom(118),t,v*.75,.1),'w':lambda:P['c'].pon(tom(84),t,v*.8,.5),'k':lambda:P['h'].pon(palma(),t,v*.5,-.1),'m':lambda:P['h'].pon(pandero(),t,v*.4,.45),'n':lambda:P['h'].pon(pandero(1),t,v*.4,.45)}[k]()

def neon():
    # fusión a toda pastilla: bajo de pulgar, guitarra solista, metales de sinte y batería con puerta. 174 pulsos, si menor
    bpm=174; s=60/bpm/4; B=16*s; nb=56; P={k:Pista(nb*B+4) for k in 'b c h bajo gtr lead met arp pad'.split()}
    A=[('b2',"b3 d4 f#4 a4"),('g2',"b3 d4 f#4 g4"),('a2',"c#4 e4 a4 b4"),('f#2',"c#4 e4 f#4 a4"),('b2',"b3 d4 f#4 a4"),('g2',"b3 d4 f#4 a4"),('e2',"b3 d4 e4 g4"),('f#2',"a#3 c#4 e4 f#4")]
    Bc=[('d2',"d4 f#4 a4 e5"),('a2',"c#4 e4 a4 e5"),('b2',"d4 f#4 b4 c#5"),('g2',"d4 g4 b4 f#5"),('e2',"d4 g4 b4 e5"),('f#2',"c#4 f#4 a4 e5"),('g2',"d4 g4 a4 d5"),('a2',"c#4 e4 a4 d5")]
    C=[('d2',"f4 a4 c5 e5"),('d2',"f4 a4 c5 e5"),('bb1',"f4 a4 bb4 d5"),('c2',"e4 g4 bb4 d5"),('d2',"f4 a4 c5 e5"),('d2',"f4 a4 c5 e5"),('g2',"f4 bb4 d5 a5"),('a2',"g4 c#5 e5 a5")]
    forma=[('I',A,0)]*4+[('A',A,0)]*8+[('A2',A,0)]*8+[('B',Bc,0)]*8+[('C',C,0)]*8+[('S',A,0)]*8+[('B2',Bc,0)]*8+[('F',A,0)]*4
    cnt={}
    slap=[(0,2,0),(2,1,0),(3,1,12),(5,1,0),(6,2,7),(8,1,0),(9,1,12),(10,1,10),(12,1,0),(13,1,0),(14,1,12),(15,1,14)]
    slap2=[(0,1.5,0),(2,1,12),(3,1,0),(4,1.5,0),(6,1,12),(7,1,0),(8,1.5,0),(10,1,12),(11,1,7),(12,1.5,10),(14,2,12)]
    for i,(sec,pr,_) in enumerate(forma):
        j=cnt.get(sec,0); cnt[sec]=j+1; t0=i*B; r,ch=pr[j%8]; r=nota(r); ch=ac(ch)
        if r<30: r+=12
        # batería
        fin=(j%8==7) or (sec in('I','F') and j%4==3)
        if sec=='I': d={'h':"x-x-x-x-x-x-x-x-",'b':"x...x...x...x...",'k':"....x.......x..."} if j<3 else {'c':"x.xxx.xxoxxxxxxx",'b':"x...x...x.x.x.x."}
        elif sec in('B','B2'): d={'b':"x..x..x.x..x..x.",'c':"....x.......x...",'r':"x-o-x-o-x-o-x-o-",'m':"..x...x...x...x."}
        elif sec=='C': d={'b':"x.....x.x.x.....",'c':"....x..'.'..x..'",'h':"x-xxx-xxx-xxx-xx"}
        else: d={'b':"x.x...x.x.x..x..",'c':"....x..'.-..x...",'h':"x-x-x-x-x-x-x-x-",'g':".......o.......o"}
        if fin and sec!='I': d={'b':"x.x...x.x...x.x.",'c':"....x...xx......",'t':"..........xx....",'u':"............xx..",'w':"..............xx",'h':"x-x-x-x-........"}
        if j==0 and sec!='I': d=dict(d); d['p']="x..............."
        bateria(P,t0,B,s,d,1)
        # bajo
        for (a,du,iv) in (slap2 if sec in('B','B2') else slap):
            if sec=='I' and j<2: continue
            m=r+iv; pop=iv>=10; P['bajo'].pon(bajo_slap(m,du*s*.88,pop),t0+a*s,.85 if not pop else .7)
        # acordes
        if sec in('A','A2','S'):
            for a,du in((0,1.5),(3,1),(6,2.5),(11,1),(14,1.5)): P['met'].pon(supersierra([m+0 for m in ch],du*s*.8,900,6500,.07,.003,.03),t0+a*s,.42)
        if sec in('B','B2'):
            P['pad'].pon(supersierra(ch,B*.98,900,2600,.8,.03,.12),t0,.55)
            for a,du in((0,3),(6,2),(12,2)): P['met'].pon(acorde_metal([m+12 for m in ch[:3]],du*s*.8),t0+a*s,.42)
        if sec=='C': P['pad'].pon(supersierra(ch,B*.98,500,1700,.6,.02,.1),t0,.5)
        if sec in('I','A2','C','F','S'):
            ar=[0,1,2,3,2,1,3,2,0,2,1,3,2,3,1,2]
            for a in range(16):
                m=ch[ar[a]]+12; n=int(s*1.9*SR); x=pulso(n2f(m),n,.25)*env(n,.002,.05,.15,.03,s*.7); P['arp'].pon(filtro_env(x,900+2600*(a/16 if sec=='I' else .5),6000,.04),t0+a*s,.30,.7*np.sin(a*1.3))
        if sec in('A','A2','F') : P['gtr'].pon(guitarra([r+12,r+19],.9*s*2,0,0,9),t0,.42,-.55); P['gtr'].pon(guitarra([r+12,r+19],.9*s*2,0,0,9),t0+6*s,.38,.55)
        if sec in('B2','S'):
            for a in(0,3,6,8,11,14): P['gtr'].pon(guitarra([r+12,r+19,r+24],1.6*s,0,0,9),t0+a*s,.30,-.6 if a%2 else .6)
    def canta(txt,comp,f,pista,v,oct=0,pn=0.,dob=None):
        ant=None
        for a,du,ms in mel(txt):
            m=ms[0]+oct; x=f(m,du*s*.93,ant); P[pista].pon(x,comp*B+a*s,v,pn); 
            if dob is not None: P[pista].pon(f(m+dob,du*s*.93,None),comp*B+a*s,v*.6,-pn)
            ant=m
    L=lambda m,d,ant:lead(m,d,0,.35,ant); G=lambda m,d,ant:guitarra(m,d,7,-1.2 if d>.3 else -.4,6.)
    temaA="f#5:3 b5:3 c#6:2 d6:4 c#6:2 b5:2 | a5:3 b5:3 g5:6 -:2 d5:2 | e5:3 a5:3 b5:2 c#6:4 b5:2 a5:2 | f#5:6 a5:2 c#6:2 b5:6 | f#5:3 b5:3 c#6:2 d6:4 e6:2 f#6:2 | g6:3 f#6:3 d6:6 -:2 b5:2 | e6:2 d6:2 c#6:2 b5:2 c#6:3 d6:3 e6:2 | c#6:4 a#5:4 f#5:4 a#5:2 c#6:2"
    temaA2="f#5:3 b5:3 c#6:2 d6:4 f#6:4 | e6:3 d6:3 b5:6 -:2 d6:2 | c#6:3 b5:3 a5:2 e6:6 c#6:2 | a5:3 c#6:3 f#6:8 e6:2 | d6:3 c#6:3 b5:2 f#6:4 a6:4 | g6:3 f#6:3 d6:4 b5:2 d6:2 g6:2 | b6:2 a6:2 g6:2 e6:2 g6:3 f#6:3 e6:2 | f#6:10 c#6:2 e6:2 f#6:2"
    temaB="a5:6 d6:6 f#6:4 | e6:8 c#6:4 a5:4 | b5:6 d6:6 c#6:4 | b5:8 g5:4 b5:4 | g5:6 b5:6 e6:4 | c#6:8 a5:4 c#6:4 | d6:6 e6:6 f#6:4 | e6:12 c#6:4"
    temaB2="a5:6 d6:6 f#6:4 | a6:8 e6:4 c#6:4 | b5:6 d6:6 f#6:4 | g6:8 d6:4 b5:4 | b5:6 e6:6 g6:4 | f#6:8 c#6:4 a5:4 | g6:6 f#6:6 e6:4 | a6:14 -:2"
    canta(temaA,4,L,'lead',.62,0,.12); canta(temaA2,12,G,'lead',.72,0,-.1); canta(temaB,20,L,'lead',.6,0,.1,-12)
    # sección C: preguntas de metales y respuestas de guitarra
    pc="d5+a5:2 -:1 f5+c6:2 -:1 d5+a5:2 -:8 | -:16 | bb4+f5:2 -:1 d5+a5:2 -:1 f5+bb5:2 -:8 | -:16 | d5+a5:2 -:1 f5+c6:2 -:1 a5+e6:2 -:8 | -:16 | g5+d6:3 f5+bb5:3 d5+a5:2 g5+d6:8 | a5+e6:3 g5+c#6:3 e5+a5:2 a5+e6:8"
    for a,du,ms in mel(pc): P['met'].pon(acorde_metal(ms+[ms[0]-12],du*s*.85,1.2),28*B+a*s,.62)
    rc="-:16 | a5:1 c6:1 d6:2 f6:1 e6:1 d6:2 c6:1 d6:1 a5:2 c6:2 d6:2 | -:16 | c6:1 d6:1 e6:2 g6:1 f6:1 e6:2 d6:1 e6:1 c6:2 bb5:2 g5:2 | -:16 | d6:1 e6:1 f6:1 a6:1 g6:1 f6:1 e6:1 d6:1 c6:1 d6:1 e6:1 c6:1 a5:4"
    canta(rc,28,G,'lead',.7,0,.15)
    # solo de guitarra: carreras de semicorcheas sobre los acordes de A
    esc=[59,61,62,64,66,67,69,71,73,74,76,78,79,81,83,85,86]; r2=np.random.default_rng(21); sol=[]; pos=9
    mot=[[0,1,2,1],[0,2,1,3],[3,2,1,0],[0,-1,1,0],[0,3,2,1]]
    for b in range(8):
        for q in range(4):
            if b in(1,3,5) and q>=2: 
                if q==2: sol.append((b*16+8,7,esc[min(16,pos+2)]))
                continue
            if b==7: 
                if q==0: sol.append((b*16,14,78)); 
                continue
            mm=mot[int(r2.integers(0,5))]
            for z,dz in enumerate(mm): sol.append((b*16+q*4+z,1,esc[int(np.clip(pos+dz,0,16))]))
            pos=int(np.clip(pos+r2.choice([-2,-1,1,2,3]),3,13))
    ant=None
    for a,du,m in sol: P['lead'].pon(guitarra(m+(12 if m<66 else 0),du*s*.95,8,-1.5 if du>2 else 0,6.5),36*B+a*s,.72,-.05)
    canta(temaB2,44,G,'lead',.66,0,-.12); canta(temaB2,44,L,'lead',.36,0,.35)
    canta("f#5:2 b5:2 d6:2 f#6:2 e6:2 d6:2 c#6:2 a5:2 | b5:4 d6:4 g6:8 | a6:4 g6:4 e6:4 c#6:4 | f#6:12 -:4",52,L,'lead',.55)
    mz=P['b'].b*.72+P['c'].b*.85+P['h'].b*.8+compri(P['bajo'].b,.3,4)*.92
    duck=np.ones(len(mz)); 
    e=np.abs(P['b'].b).max(1); e=np.convolve(e,np.ones(900)/900,'same'); duck=1-.35*np.clip(e/.25,0,1)
    mz+=rever(P['met'].b,1.1,.25)*.85*duck[:,None]+rever(eco(P['lead'].b,s*6,.4,.24),1.5,.2)*1.2+eco(P['arp'].b,s*3,.45,.4)*.8*duck[:,None]+rever(P['gtr'].b,.8,.15)*.8+rever(P['pad'].b,1.8,.3)*.62*duck[:,None]
    return remata(mz,nb*B)

def desierto():
    # rally por el desierto: escala frigia, guitarra con trémolo, palmas, darbuka y trompetas de película del oeste. 140 pulsos, mi
    bpm=140; s=60/bpm/4; B=16*s; nb=48; P={k:Pista(nb*B+4) for k in 'b c h perc bajo twa trom sil gtr acu coro'.split()}
    pr=[('e2',"e3 b3 e4 g#4"),('f2',"f3 c4 f4 a4"),('e2',"e3 b3 e4 g#4"),('d2',"d3 a3 d4 f4"),('e2',"e3 b3 e4 g#4"),('f2',"f3 c4 f4 a4"),('g2',"g3 b3 d4 g4"),('e2',"e3 b3 e4 g#4")]
    pB=[('a2',"a3 c4 e4 a4"),('g2',"g3 b3 d4 g4"),('f2',"f3 a3 c4 f4"),('e2',"e3 g#3 b3 e4"),('a2',"a3 c4 e4 a4"),('c3',"g3 c4 e4 g4"),('f2',"f3 a3 c4 f4"),('e2',"e3 g#3 b3 e4")]
    forma=['I']*4+['A']*8+['A2']*8+['B']*8+['C']*8+['B2']*8+['O']*4; cnt={}
    for i,sec in enumerate(forma):
        j=cnt.get(sec,0); cnt[sec]=j+1; t0=i*B; r,ch=(pB if sec[0]=='B' else pr)[j%8]; r=nota(r); ch=ac(ch)
        fin=j%8==7 or (sec in 'IO' and j==3)
        # percusión: dum - ta dum - dum ta -
        for a,k,v in((0,0,1),(3,1,.7),(4,2,.4),(6,1,.8),(8,0,.9),(10,0,.5),(11,2,.45),(12,1,.9),(14,2,.5),(15,2,.35)): P['perc'].pon(darbuka(k),t0+a*s,v*.62,.35)
        for a in(4,12): P['perc'].pon(palma(),t0+a*s,.5,-.35); P['perc'].pon(palma(),t0+a*s+.012,.35,.4)
        for a in range(0,16,2): P['perc'].pon(pandero(a%8==4),t0+a*s,.28 if a%4 else .4,-.5)
        if sec not in('I',):
            d={'b':"x...x...x...x...",'c':"....x.......x...",'h':"..x...x...x...x."} if sec!='C' else {'b':"x.......x.......",'g':"....x..o....x..o"}
            if fin: d={'b':"x...x...x.x.x.x.",'c':"....x...x.xxxxxx",'t':"........x.......",'w':"..........x.x..."}
            if j==0: d=dict(d); d['p']="x..............."
            bateria(P,t0,B,s,d,1)
        gal=[(0,0),(3,0),(4,7),(6,0),(8,12),(10,7),(11,0),(12,0),(14,7)]
        for a,iv in gal:
            if sec=='I' and j<2: continue
            P['bajo'].pon(bajo_sin(r+iv-(12 if r+iv>45 else 0),s*1.5),t0+a*s,.72)
        # rasgueo
        for a,v,u in((0,1,0),(3,.5,1),(4,.8,0),(6,.6,1),(8,.9,0),(10,.5,1),(11,.5,1),(12,.9,0),(14,.6,1)):
            P['acu'].pon(acustica(ch,s*1.4,u),t0+a*s,v*(.75 if sec!='C' else .5),.45)
        if sec[0]=='B' or sec=='A2':
            for a in(0,8) if sec!='B2' else (0,3,6,8,11,14): P['gtr'].pon(guitarra([r+12,r+19],s*(6 if sec!='B2' else 2),0,0,8),t0+a*s,.34,-.5)
        if sec in('B2','C'): P['coro'].pon(coro_voz([m+12 for m in ch[1:]],B*.97,'a'),t0,.42)
    def canta(txt,comp,f,pi,v,p=0.,oc=0):
        for a,du,ms in mel(txt):
            for z,m in enumerate(ms): P[pi].pon(f(m+oc,du*s*.93),comp*B+a*s,v*(1 if z==0 else .8),p+(.3*z))
    rif="e4:3 f4:1 g#4:2 a4:2 g#4:2 f4:2 e4:4 | f4:3 g#4:1 a4:2 c5:2 a4:2 g#4:2 f4:4 | e4:3 f4:1 g#4:2 b4:2 a4:2 g#4:2 e4:4 | d4:2 f4:2 a4:2 g#4:2 f4:4 d4:4"
    canta("e3:2 -:1 e3:1 g#3:2 a3:2 b3:4 -:4 | f3:2 -:1 f3:1 a3:2 b3:2 c4:4 -:4 | e3:2 -:1 e3:1 g#3:2 a3:2 b3:4 c4:2 b3:2 | a3:2 g#3:2 f3:2 g#3:2 e3:8",0,twang,'twa',.8,-.2)
    canta(rif+" | "+"e4:3 f4:1 g#4:2 a4:2 b4:2 c5:2 b4:4 | a4:3 c5:1 f5:4 e5:2 c5:2 a4:4 | b4:3 d5:1 g5:4 f5:2 d5:2 b4:4 | g#4:2 a4:2 b4:2 g#4:2 e4:8",4,twang,'twa',.85,-.1)
    silb="b5:6 c6:2 b5:2 a5:2 g#5:4 | a5:6 g#5:2 f5:8 | g#5:4 b5:4 e6:6 d6:2 | d6:4 c6:2 b5:2 a5:8 | b5:6 c6:2 b5:2 a5:2 g#5:4 | c6:6 b5:2 a5:8 | b5:4 d6:4 g6:4 f6:2 d6:2 | e6:14 -:2"
    canta(silb,12,silbido,'sil',.95,.05); canta(rif,12,twang,'twa',.45,-.45); canta(rif,16,twang,'twa',.45,-.45)
    tr="e5+c5:6 e5+c5:1 e5+c5:1 a5+e5:4 b5+g5:4 | b5+g5:6 a5+f5:2 g5+d5:8 | a5+f5:3 g5+e5:3 f5+c5:2 a5+f5:4 c6+a5:4 | b5+g#5:12 -:4 | e5+c5:6 e5+c5:1 e5+c5:1 a5+e5:4 c6+a5:4 | e6+c6:6 d6+b5:2 c6+g5:8 | c6+a5:3 b5+g5:3 a5+f5:2 c6+a5:4 a5+f5:4 | g#5+e5:4 b5+g#5:4 e6+b5:8"
    TM=lambda m,d:metal(m,d,1.25,.012)
    canta(tr,20,TM,'trom',.72,-.15); canta(tr,36,TM,'trom',.78,-.15)
    canta("e5:8 f5:4 g#5:4 | a5:6 g#5:2 f5:8 | g#5:4 a5:4 b5:8 | a5:2 g#5:2 f5:4 d5:8 | e5:4 g#5:4 b5:4 d6:4 | c6:6 b5:2 a5:8 | b5:2 a5:2 g#5:2 f5:2 g5:4 d5:4 | e5:16",28,twang,'twa',1.0,.1)
    canta(silb.split(' | ')[0]+" | "+silb.split(' | ')[1]+" | "+silb.split(' | ')[2]+" | e6:14 -:2",36,silbido,'sil',.6,.3); canta(silb.split(' | ')[4]+" | "+silb.split(' | ')[5]+" | a5:8 c6:8 | b5:16",40,silbido,'sil',.6,.3)
    canta(rif,44,twang,'twa',.9,0)
    mz=P['b'].b*.9+P['c'].b*.6+P['h'].b*.55+rever(P['perc'].b,.7,.22)*.95+P['bajo'].b*.85+rever(P['twa'].b,2.0,.42,3800)*.85+rever(P['trom'].b,1.7,.32)*.95+rever(eco(P['sil'].b,s*4,.3,.2),2.4,.45)*.85+rever(P['gtr'].b,1.,.2)*.7+rever(P['acu'].b,1.,.15)*.75+rever(P['coro'].b,2.4,.5)*.6
    return remata(mz,nb*B)

def taller():
    # taller de noche: funk tranquilo con piano eléctrico y llaves inglesas de percusión. 94 pulsos, con balanceo
    bpm=94; s=60/bpm/4; B=16*s; nb=24; P={k:Pista(nb*B+4) for k in 'b c h llave bajo rho gtr lead'.split()}; sw=lambda a:(a+(.28 if a%2==1 else 0))*s
    pr=[('d2',"f3 a3 c4 e4"),('g2',"f3 a3 b3 e4"),('c2',"e3 g3 b3 d4"),('a1',"c#3 g3 bb3 f4"),('d2',"f3 a3 c4 e4"),('e2',"g3 bb3 d4 f#4"),('f2',"a3 c4 e4 g4"),('a1',"g3 c#4 f4 bb4")]
    for i in range(nb):
        t0=i*B; r,ch=pr[i%8]; r=nota(r); r=r+12 if r<33 else r; ch=ac(ch); j=i%8
        for a,v in((0,1),(7,.6),(10,.9)) if i%2==0 else ((0,1),(3,.5),(10,.9),(15,.4)): P['b'].pon(bombo(1),t0+sw(a),v*.85)
        for a in(4,12): P['c'].pon(caja(1),t0+sw(a),.72); P['c'].pon(palma(),t0+sw(a),.28,.2)
        for a in(7,9,15): P['c'].pon(caja(1),t0+sw(a),.12)
        for a in range(16): P['h'].pon(charles(a in(6,14) and i%2==1),t0+sw(a),(.36 if a%4==0 else (.26 if a%2==0 else .15)),.3)
        for a,f,v in((2,1900,.22),(6,2450,.16),(11,1500,.2),(14,2900,.12)) if i>=4 else (): P['llave'].pon(llave(f),t0+sw(a),v,-.5+.09*a)
        for a,du,iv in((0,3,0),(3,1,0),(6,1,7),(7,2,10),(10,2,12),(13,1,10),(14,2,7)) if i%2==0 else ((0,2,0),(3,1,12),(4,2,10),(7,1,7),(8,2,0),(11,1,3 if ch[0]%12!=1 else 4),(12,2,5),(14,2,7)): P['bajo'].pon(bajo_slap(r+iv,du*s*.8,iv>=12),t0+sw(a),.62)
        for a,du,v in((0,5,1),(7,2,.6),(10,5,.8)): P['rho'].pon(rhodes(ch,du*s,v),t0+sw(a),.95)
        if i>=8:
            for a in(2,3,6,10,11,14): n=int(.05*SR); x=bf(sum(cuerda(n2f(m+12),.06,.9,.96) for m in ch[1:]),900,4500)*np.exp(-np.arange(int(.06*SR))/SR/.018); P['gtr'].pon(x,t0+sw(a),.16,.6)
    m1="a4:3 c5:1 d5:4 -:2 f5:2 e5:2 c5:2 | d5:6 b4:2 -:4 a4:2 b4:2 | c5:3 b4:1 g4:4 -:2 e4:2 g4:2 b4:2 | bb4:3 a4:3 g4:2 e4:8 | a4:3 c5:1 d5:4 -:2 f5:2 g5:2 a5:2 | f#5:4 d5:4 bb4:4 d5:4 | c5:3 e5:3 g5:4 e5:2 c5:2 a4:2 | bb4:4 a4:4 -:8"
    for c0 in(8,16):
        for a,du,ms in mel(m1):
            P['lead'].pon(rhodes([ms[0]+12],du*s*.9,1.6) if c0==8 else pan(silbido(ms[0]+12,du*s*.9),.1),c0*B+sw(int(a)%16)+int(a)//16*B,1.0 if c0==8 else .5)
    mz=P['b'].b+P['c'].b*.85+P['h'].b*.8+rever(P['llave'].b,1.3,.5)*.75+compri(P['bajo'].b,.3,3)*.95+rever(coro(P['rho'].b),1.2,.2)*.95+rever(P['gtr'].b,.6,.2)*.8+rever(eco(P['lead'].b,s*3,.35,.25),1.4,.3)*.8
    return remata(mz,nb*B,.85)

def piedra():
    # torre, catedral y cavernas: tambores grandes, coro, órgano y cuerdas en carrera. 150 pulsos, re menor
    bpm=150; s=60/bpm/4; B=16*s; nb=40; P={k:Pista(nb*B+5) for k in 'tai c h bajo cue coro org met'.split()}
    pr=[('d2',"d4 f4 a4"),('bb1',"d4 f4 bb4"),('f2',"c4 f4 a4"),('c2',"c4 e4 g4"),('d2',"d4 f4 a4"),('g1',"d4 g4 bb4"),('a1',"c#4 e4 a4"),('a1',"c#4 e4 g4")]
    pB=[('bb1',"d4 f4 bb4"),('c2',"e4 g4 c5"),('d2',"f4 a4 d5"),('f2',"f4 a4 c5"),('g1',"g4 bb4 d5"),('d2',"f4 a4 d5"),('e2',"g4 bb4 d5"),('a1',"a4 c#5 e5")]
    forma=['A']*8+['A2']*8+['B']*8+['C']*8+['B2']*8; cnt={}
    for i,sec in enumerate(forma):
        j=cnt.get(sec,0); cnt[sec]=j+1; t0=i*B; r,ch=(pB if sec[0]=='B' else pr)[j]; r=nota(r); r=r+12 if r<34 else r; ch=ac(ch)
        for a,f,v in((0,62,1),(3,62,.5),(6,78,.7),(8,62,.8),(11,78,.45),(12,95,.8),(14,95,.6)) if sec!='C' else ((0,62,1),(8,62,.6),(14,78,.4),(15,78,.5)): P['tai'].pon(taiko(f),t0+a*s,v*.75,-.3 if f>70 else .1)
        if j==7:
            for a in range(8,16): P['tai'].pon(taiko(78+4*(a-8)),t0+a*s,.45+.05*(a-8),(a-12)*.12)
        if sec in('A2','B','B2'): bateria(P if 'b' in P else {**P,'b':P['tai']},t0,B,s,{'c':"....x.......x...",'h':"x.-.x.-.x.-.x.-.",'b':"x.....x.x......."} if sec!='A2' else {'g':"x..x..x.x..x..xx"},1)
        if j==0: P['h'].pon(plato(1),t0,.6)
        ost=[0,1,2,1,0,2,1,2,0,1,2,1,2,1,0,1]
        for a in range(16): P['cue'].pon(cuerdas(ch[ost[a]]+(12 if sec in('B2',) else 0),s*.8,.006,.03),t0+a*s,.55 if a%4==0 else .38)
        for a in(0,6,8,14) if sec!='C' else (0,): P['bajo'].pon(bajo_sin(r,s*(2 if sec!='C' else 14)),t0+a*s,.7); P['bajo'].pon(cuerdas([r+12],s*(2 if sec!='C' else 14)),t0+a*s,.5)
        P['org'].pon(organo([r+12]+ch,B*.96),t0,.34 if sec!='C' else .6)
        if sec in('A2','B','B2','C'): P['coro'].pon(coro_voz([m+(12 if sec!='C' else 0) for m in ch],B*.96,'a' if sec!='C' else 'o'),t0,.75 if sec!='C' else .95)
    def canta(txt,c,f,pi,v,p=0.):
        for a,du,ms in mel(txt):
            for z,m in enumerate(ms): P[pi].pon(f(m,du*s*.95),c*B+a*s,v,p+.35*z)
    TR=lambda m,d:metal(m,d,1.,.03)
    tA="d5:6 e5:2 f5:4 a5:4 | bb5:8 a5:4 f5:4 | a5:6 g5:2 f5:4 c5:4 | e5:10 c5:2 d5:2 e5:2 | f5:6 e5:2 d5:4 a5:4 | bb5:6 a5:2 g5:4 d5:4 | e5:6 f5:2 g5:4 a5:4 | a5:12 -:4"
    tB="d6+bb5:8 c6+a5:4 bb5+f5:4 | c6+g5:8 g5+e5:4 c6+g5:4 | d6+a5:6 e6+c6:2 f6+d6:8 | f6+c6:4 e6+c6:4 d6+a5:4 c6+a5:4 | d6+bb5:8 g5+d5:4 bb5+g5:4 | a5+f5:6 bb5+g5:2 a5+f5:4 f5+d5:4 | g5+d5:4 a5+e5:4 bb5+g5:4 d6+bb5:4 | c#6+a5:12 e6+c#6:4"
    canta(tA,8,TR,'met',.8,-.2); canta(tB,16,TR,'met',.72,-.2); canta(tB,32,TR,'met',.78,-.2)
    canta("d5:16 | d5:12 f5:4 | c5:16 | e5:12 g5:4 | a5:16 | g5:8 bb5:8 | a5:8 g5:4 e5:4 | a5:16",24,lambda m,d:campana(m+12,2.0),'met',.7,.2)
    for a,du,ms in mel(tB): P['cue'].pon(cuerdas([m+12 for m in ms],du*s*.95),32*B+a*s,.45)
    mz=P['tai'].b*.66+P['c'].b*.65+P['h'].b*.6+rever(P['bajo'].b,1.2,.15)*.8+rever(P['cue'].b,1.8,.35)*.85+rever(P['coro'].b,3.2,.6)*.7+rever(P['org'].b,3.2,.5)*.6+rever(P['met'].b,2.4,.45)*.85
    return remata(mz,nb*B)

def valle():
    # carretera verde: ska con acordeón, metales y guitarra a contratiempo. 158 pulsos, sol mayor
    bpm=158; s=60/bpm/4; B=16*s; nb=40; P={k:Pista(nb*B+4) for k in 'b c h bajo acu acor met lead'.split()}
    pr=[('g2',"g3 b3 d4 g4"),('e2',"g3 b3 e4 g4"),('c2',"g3 c4 e4 g4"),('d2',"f#3 a3 d4 f#4"),('g2',"g3 b3 d4 g4"),('b2',"f#3 b3 d4 f#4"),('c2',"g3 c4 e4 g4"),('d2',"f#3 a3 c4 f#4")]
    pB=[('c2',"g3 c4 e4 g4"),('d2',"f#3 a3 d4 f#4"),('b2',"f#3 b3 d4 f#4"),('e2',"g3 b3 e4 g4"),('a2',"g3 c4 e4 a4"),('d2',"f#3 a3 d4 a4"),('g2',"g3 b3 d4 g4"),('g2',"g3 b3 f4 g4")]
    forma=['A']*8+['A2']*8+['B']*8+['A3']*8+['B2']*8; cnt={}
    for i,sec in enumerate(forma):
        j=cnt.get(sec,0); cnt[sec]=j+1; t0=i*B; r,ch=(pB if sec[0]=='B' else pr)[j]; r=nota(r); ch=ac(ch); r=r+12 if r<33 else r
        d={'b':"x.......x.......",'c':"....x.......x...",'h':"x.x.x.x.x.x.x.x.",'m':"..x...x...x...x."}
        if j==7: d={'b':"x...x...x...x...",'c':"....x...x.x.xxxx",'t':"......x.........",'h':"x.x.x.x........."}
        if j==0: d=dict(d); d['p']="x..............."
        bateria(P,t0,B,s,d,1)
        for a,iv in((0,0),(2,4),(4,7),(6,9),(8,12),(10,9),(12,7),(14,4)): 
            iv=iv if ch[0]%12 not in(4,11,9) or iv!=4 else 3; P['bajo'].pon(bajo_sin(r+iv-(12 if r+iv>52 else 0),s*1.7),t0+a*s,.62)
        for a in(2,6,10,14): P['acu'].pon(acustica([m+12 for m in ch],s*.7,a%4==2),t0+a*s,.95,.4); P['acor'].pon(acordeon(ch[1:],s*.8),t0+a*s,.38,)
        if sec in('A2','B2','A3'):
            for a,du in((0,2),(3,1),(6,2),(12,3)): P['met'].pon(acorde_metal([m+12 for m in ch[1:]],du*s*.75),t0+a*s,.38)
    def canta(txt,c,f,pi,v,p=0.):
        for a,du,ms in mel(txt):
            for z,m in enumerate(ms): P[pi].pon(f(m,du*s*.92),c*B+a*s,v,p)
    tA="d5:2 g5:2 b5:4 a5:2 g5:2 e5:4 | g5:2 e5:2 b4:4 e5:2 g5:2 b5:4 | c6:4 b5:2 a5:2 g5:4 e5:4 | f#5:4 a5:4 d5:8 | d5:2 g5:2 b5:4 d6:2 b5:2 g5:4 | f#5:2 b5:2 d6:4 c6:2 b5:2 f#5:4 | e5:2 g5:2 c6:4 b5:2 a5:2 g5:4 | a5:4 f#5:4 g5:2 a5:2 b5:2 c6:2"
    tB="e6:6 d6:2 c6:4 g5:4 | f#5:4 a5:4 d6:8 | d6:6 c6:2 b5:4 f#5:4 | g5:4 b5:4 e6:8 | c6:4 e6:4 a6:4 g6:4 | f#6:6 e6:2 d6:4 a5:4 | b5:4 d6:4 g6:8 | f6:6 d6:2 b5:4 g5:4"
    canta(tA,0,lambda m,d:acordeon([m],d),'acor',.95); canta(tA,8,lambda m,d:metal(m,d,1.2),'met',.7,-.2); canta(tA,8,lambda m,d:acordeon([m-12],d),'acor',.5)
    canta(tB,16,silbido,'lead',.9); canta(tB,16,lambda m,d:acordeon([m-12],d),'acor',.6); canta(tA,24,lambda m,d:twang(m,d),'lead',.8); canta(tB,32,lambda m,d:metal(m,d,1.2),'met',.72,-.2); canta(tB,32,silbido,'lead',.55,.3)
    mz=P['b'].b*.9+P['c'].b*.65+P['h'].b*.6+P['bajo'].b*.85+rever(P['acu'].b,.8,.18)*.8+rever(P['acor'].b,1.,.2)*.85+rever(P['met'].b,1.2,.25)*.85+rever(P['lead'].b,1.6,.35)*.85
    return remata(mz,nb*B)

def costa():
    # carretera de la costa: samba-fusión de verano con piano eléctrico, campanas de acero, metales y bajo de pulgar. 134 pulsos, re mayor
    bpm=134; s=60/bpm/4; B=16*s; nb=56; P={k:Pista(nb*B+4) for k in 'b c h con bajo rho ace met lead pad gtr'.split()}
    pA=[('g2',"b3 d4 f#4 a4"),('f#2',"a3 c#4 e4 a4"),('e2',"g3 b3 d4 f#4"),('a2',"g3 b3 c#4 f#4"),('g2',"b3 d4 f#4 a4"),('b2',"a3 d#4 f#4 b4"),('e2',"g3 b3 d4 f#4"),('d2',"a3 c#4 f#4 a4")]
    pB=[('b2',"a3 d4 f#4 a4"),('e2',"g#3 b3 d4 f#4"),('a2',"g#3 c#4 e4 g#4"),('f#2',"a#3 c#4 e4 g4"),('b2',"a3 d4 f#4 a4"),('e2',"g#3 b3 d4 f#4"),('c2',"b3 d4 e4 g4"),('a2',"a3 b3 d4 g4")]
    pC=[('d2',"a3 c#4 e4 f#4"),('d2',"a3 c#4 e4 f#4"),('f2',"a3 c4 e4 g4"),('f2',"a3 c4 e4 g4"),('bb1',"a3 d4 f4 a4"),('bb1',"a3 d4 f4 a4"),('c2',"g3 b3 d4 e4"),('a1',"g3 b3 c#4 e4")]
    forma=['I']*4+['A']*8+['A2']*8+['B']*8+['C']*8+['S']*8+['B2']*8+['O']*4; cnt={}
    for i,sec in enumerate(forma):
        j=cnt.get(sec,0); cnt[sec]=j+1; t0=i*B; r,ch={'B':pB,'C':pC}.get(sec[0],pA)[j%8]; r=nota(r); r=r+12 if r<33 else r; ch=ac(ch); fin=j%8==7 or (sec in 'IO' and j==3)
        # percusión de playa: maraca, congas y clave
        for a in range(16): P['h'].pon(pandero(0),t0+a*s,[.20,.09,.13,.10][a%4],.45)
        for a,f,v in((2,205,.30),(3,205,.24),(6,150,.42),(7,205,.22),(10,205,.30),(11,205,.24),(13,150,.30),(14,150,.46),(15,205,.22)): P['con'].pon(tom(f),t0+a*s,v*.62,-.45 if f>180 else -.15)
        for a in ((0,3,6,10,12) if i%2==0 else (2,4,8,11,14)): P['con'].pon(caja(1),t0+a*s,.20,.5)
        if sec!='I' or j>=2:
            d={'b':"x..xo..xx..xo..x",'h':"x-x-x-x-x-x-x-x-",'c':"....x.......x..."}
            if sec=='C': d={'b':"x.......x..x....",'r':"x.o.x.o.x.o.x.o.",'g':"....x..o....x..."}
            if sec[0]=='B' or sec=='S': d={'b':"x..xo..xx..xo..x",'r':"x.xox.xox.xox.xo",'c':"....x.......x..'",'m':"..x...x...x...x."}
            if fin: d={'b':"x..xo..xx.x.x.x.",'c':"....x...x.xxxxxx",'t':"......x.x.......",'u':"..........xx....",'w':"............xxxx"}
            if j==0: d=dict(d); d['p']="x..............."
            bateria(P,t0,B,s,d,1)
        q=7 if sec!='C' else 7; ba=((0,2.4,0),(3,1,0),(4,2.4,q),(7,1,q),(8,2.4,0),(11,1,12),(12,2,q),(14,1,10 if ch[0]%12 not in(9,8) else 9),(15,1,11)) if sec!='C' else ((0,5,0),(6,2,7),(8,5,0),(14,2,12))
        for a,du,iv in ba:
            if sec=='I' and j<2: continue
            P['bajo'].pon(bajo_slap(r+iv,du*s*.85,iv>=12),t0+a*s,.74)
        # montuno del piano eléctrico
        for a,du,v in((0,2,.9),(3,2,.75),(6,1.6,.8),(9,1,.55),(10,2,.8),(13,2,.7)) if sec!='C' else ((0,7,.9),(8,6,.7)): P['rho'].pon(rhodes(ch,du*s*.9,v),t0+a*s,.80)
        if sec in('A2','B','B2','S','O'):
            for a in(2,3,6,10,11,14): x=bf(sum(cuerda(n2f(m+12),.06,.9,.96) for m in ch[1:]),900,5000)*np.exp(-np.arange(int(.06*SR))/SR/.02); P['gtr'].pon(x,t0+a*s,.20,.62)
        if sec in('B','B2','C'): P['pad'].pon(supersierra([m for m in ch],B*.97,700,2400,.7,.05,.12),t0,.40)
        if sec in('A2','S','B2') and j%2==1:
            for a,du in((10,1),(12,1),(14,2)): P['met'].pon(acorde_metal([m+12 for m in ch[1:]],du*s*.8,1.1),t0+a*s,.40)
    def canta(txt,c,f,pi,v,p=0.,oc=0):
        ant=None
        for a,du,ms in mel(txt):
            for z,m in enumerate(ms): P[pi].pon(f(m+oc,du*s*.93),c*B+a*s,v*(1 if z==0 else .8),p+.25*z)
    ACE=lambda m,d:campana(m,max(d,.5),.55); SIL=lambda m,d:silbido(m,d); MET=lambda m,d:metal(m,d,1.2,.012); L=lambda m,d:lead(m,d,0,.35,None); G=lambda m,d:guitarra(m,d,6.5,-.8 if d>.3 else -.2,4.5)
    canta("a5:2 b5:1 d6:2 b5:1 a5:2 f#5:4 -:4 | a5:2 b5:1 d6:2 e6:1 d6:2 a5:4 -:4 | b5:2 d6:1 f#6:2 e6:1 d6:2 b5:4 -:4 | c#6:2 b5:2 a5:2 g5:2 f#5:2 e5:2 f#5:2 g5:2",0,ACE,'ace',.60,.2)
    tA="a5:3 b5:3 d6:6 -:2 b5:2 | c#6:3 b5:3 a5:4 e5:6 | f#5:3 g5:3 b5:6 -:2 d6:2 | c#6:6 b5:2 g5:4 e5:4 | a5:3 b5:3 d6:4 f#6:4 e6:2 | d#6:3 c#6:3 b5:4 f#5:6 | g5:3 b5:3 d6:4 c#6:2 b5:2 a5:2 | f#5:12 -:4"
    canta(tA,4,SIL,'lead',.85); canta(tA,4,ACE,'ace',.42,-.35)
    tA2="a5:3 b5:3 d6:6 e6:2 f#6:2 | e6:3 c#6:3 a5:6 -:2 b5:2 | b5:3 d6:3 g6:4 f#6:2 e6:2 d6:2 | e6:6 c#6:2 b5:4 a5:4 | b5:3 d6:3 f#6:4 a6:4 f#6:2 | f#6:3 d#6:3 b5:6 -:2 b5:2 | e6:2 d6:2 b5:2 g5:2 c#6:2 b5:2 a5:2 g5:2 | a5:4 f#5:4 d5:6 -:2"
    canta(tA2,12,MET,'met',.66,-.15); canta(tA2,12,SIL,'lead',.42,.35)
    tB="f#5+d5:6 a5+f#5:6 b5+g#5:4 | g#5+e5:8 f#5+d5:4 e5+b4:4 | e5+c#5:4 a5+e5:4 c#6+g#5:6 b5+g#5:2 | a#5+e5:8 c#6+g5:8 | d6+b5:6 c#6+a5:2 b5+f#5:4 a5+f#5:4 | b5+g#5:6 e6+b5:6 d6+b5:4 | e6+b5:6 d6+g5:2 b5+g5:4 g5+e5:4 | a5+d5:8 b5+e5:4 c#6+g5:4"
    canta(tB,20,MET,'met',.68,-.2)
    canta("c#6:4 a5:4 e6:8 | f#6:4 e6:2 c#6:2 a5:8 | c6:4 a5:4 e6:8 | g6:4 e6:2 c6:2 a5:8 | d6:4 f6:4 a6:8 | f6:2 e6:2 d6:2 c6:2 a5:8 | b5:4 d6:4 e6:4 g6:4 | c#6:4 e6:4 g6:4 a6:4",28,ACE,'ace',.72,.15)
    so="f#5:2 a5:1 b5:1 d6:2 b5:1 d6:1 f#6:4 e6:1 d6:1 b5:2 | c#6:3 e6:1 a6:4 g#6:2 e6:2 c#6:2 a5:2 | b5:1 d6:1 e6:1 f#6:1 g6:4 f#6:2 d6:2 b5:4 | c#6:2 e6:2 g6:2 f#6:2 e6:2 c#6:2 b5:2 a5:2 | d6:1 e6:1 f#6:2 a6:4 b6:4 a6:2 f#6:2 | f#6:2 d#6:2 b5:2 f#5:2 b5:2 d#6:2 f#6:2 b6:2 | g6:3 f#6:1 e6:2 d6:2 c#6:2 e6:2 a6:4 | f#6:12 -:4"
    canta(so,36,G,'lead',.62,-.05); canta(tB,44,MET,'met',.66,-.2); canta(tB,44,L,'lead',.34,.3,0)
    canta("a5:2 b5:1 d6:2 b5:1 a5:2 f#5:4 -:4 | a5:2 b5:1 d6:2 e6:1 d6:2 a5:4 -:4 | b5:2 d6:1 f#6:2 e6:1 d6:2 b5:4 -:4 | a5:2 b5:2 d6:2 e6:2 f#6:2 e6:2 d6:2 b5:2",52,ACE,'ace',.60,.2)
    mz=P['b'].b*.88+P['c'].b*.62+P['h'].b*.55+rever(P['con'].b,.9,.2)*.9+compri(P['bajo'].b,.3,3)*.86+rever(coro(P['rho'].b),1.1,.18)*.92+rever(P['ace'].b,1.6,.32)*.80+rever(P['met'].b,1.3,.26)*.86+rever(eco(P['lead'].b,s*3,.28,.18),1.6,.32)*.86+rever(P['pad'].b,1.8,.35)*.55+rever(P['gtr'].b,.7,.2)*.7
    return remata(mz,nb*B)

def abismo():
    # la fábrica y las piscinas: máquina que late, golpes de llave inglesa, coro y campanas mojadas con mucho eco. 136 pulsos, do# menor
    bpm=136; s=60/bpm/4; B=16*s; nb=44; P={k:Pista(nb*B+5) for k in 'b c h fer bajo sec camp coro pad met lead gtr'.split()}
    pA=[('c#2',"g#3 c#4 e4"),('c#2',"g#3 c#4 e4"),('a1',"a3 c#4 e4"),('b1',"f#3 b3 d#4"),('c#2',"g#3 c#4 e4"),('e2',"g#3 b3 e4"),('d2',"a3 d4 f#4"),('g#1',"g#3 c4 d#4")]
    pW=[('a1',"e4 g#4 c#5"),('e2',"e4 g#4 b4"),('f#2',"c#4 e4 a4"),('c#2',"e4 g#4 c#5"),('a1',"e4 a4 c#5"),('b1',"d#4 f#4 b4"),('g#1',"d#4 g#4 b4"),('g#1',"d#4 f#4 c5")]
    pB=[('c#2',"e4 g#4 c#5"),('a1',"e4 a4 c#5"),('e2',"e4 g#4 b4"),('b1',"d#4 f#4 b4"),('c#2',"e4 g#4 c#5"),('a1',"e4 a4 c#5"),('d2',"f#4 a4 d5"),('g#1',"d#4 g#4 c5")]
    forma=['I']*4+['A']*8+['A2']*8+['W']*8+['B']*8+['B2']*8; cnt={}
    for i,sec in enumerate(forma):
        j=cnt.get(sec,0); cnt[sec]=j+1; t0=i*B; r,ch={'W':pW,'B':pB}.get(sec[0],pA)[j%8]; r=nota(r); r=r+12 if r<33 else r; ch=ac(ch); fin=j==7 or (sec=='I' and j==3)
        if sec!='W':          # la máquina: bombo, bajo de secuenciador y chapas
            if sec!='I': bateria(P,t0,B,s,{'b':"x...x...x...x...",'h':"..x...x...x...x." if sec=='A' else "x-o-x-o-x-o-x-ox",'c':"....x.......x..." if sec!='A' else "............x..."} if not fin else {'b':"x...x...x.x.x.x.",'c':"....x...x.x.xxxx",'t':"........x.......",'u':"..........xx....",'w':"............xxxx"},1)
            for a,f,v,p in((3,1500,.42,.5),(6,1150,.55,-.5),(10,1900,.36,.35),(11,1500,.30,.5),(14,900,.60,-.35)): P['fer'].pon(llave(f),t0+a*s,v*(.6 if sec=='I' else 1),p)
            P['fer'].pon(taiko(52),t0,.95); P['fer'].pon(taiko(70),t0+10*s,.5,.2)
            sq=[0,0,12,0,0,7,0,12,0,0,10,0,12,0,7,3 if ch[1]-ch[0]!=4 else 4]
            for a in range(16):
                if sec=='I' and j<2: continue
                n=int(s*.95*SR); f=n2f(r+sq[a]); x=(sierra(f,n)*.6+pulso(f*.5,n,.4)*.6)*env(n,.002,.05,.35,.02,s*.8); P['bajo'].pon(filtro_env(x,(500+380*np.sin((i*16+a)*.05))*(1.5 if a%4==0 else 1),180,.05,3.),t0+a*s,.62)
        else:
            for a,v in((0,.5),(6,.22),(8,.3),(12,.2)): P['h'].pon(ride(),t0+a*s,v*.5,-.35)
            P['fer'].pon(taiko(52),t0,.8); j%2 and P['fer'].pon(taiko(44),t0+12*s,.6)
            P['bajo'].pon(bajo_sin(r,B*.95),t0,.8)
        # gotas: campanas en arpegio con eco largo
        if sec in('I','W','B2') or (sec=='A' and j%2):
            pat=[0,None,1,None,2,None,None,1,None,2,None,0,None,1,None,None] if sec!='W' else [0,None,None,2,None,None,1,None,None,None,2,None,None,None,1,None]
            for a,k in enumerate(pat):
                if k is not None: P['camp'].pon(campana(ch[k]+(24 if (a+j)%3==0 else 12),1.6,.55),t0+a*s,.42 if sec!='W' else .62,.6*np.sin(a*1.7+j))
        P['pad'].pon(supersierra([m-(12 if sec[0]=='A' else 0) for m in ch],B*.98,350 if sec!='B' else 800,1300 if sec!='B2' else 2600,.9,.25,.3),t0,.5)
        if sec in('W','B','B2'): P['coro'].pon(coro_voz(ch,B*.97,'o' if sec=='W' else 'a'),t0,.85 if sec=='W' else .7)
        if sec=='B2':
            for a in(0,3,6,8,11,14): P['gtr'].pon(guitarra([r+12,r+19],1.7*s,0,0,9),t0+a*s,.30,-.6 if a%2 else .6)
        if j==0: P['h'].pon(plato(1),t0,.55)
    def canta(txt,c,f,pi,v,p=0.,oc=0):
        for a,du,ms in mel(txt):
            for z,m in enumerate(ms): P[pi].pon(f(m+oc,du*s*.94),c*B+a*s,v*(1 if z==0 else .8),p+.25*z)
    TR=lambda m,d:metal(m,d,.9,.04); L=lambda m,d:lead(m,d,0,.3,None); CA=lambda m,d:campana(m,max(d,1.4),.7)
    tA="c#4:6 d#4:2 e4:4 g#4:4 | f#4:6 e4:2 d#4:4 b3:4 | c#4:4 e4:4 a4:6 g#4:2 | f#4:8 d#4:4 f#4:4 | g#4:6 a4:2 g#4:4 e4:4 | b4:8 g#4:4 e4:4 | a4:6 f#4:2 d4:4 f#4:4 | g#4:12 -:4"
    canta(tA,12,TR,'met',.82,-.15); canta(tA,12,TR,'met',.45,.25,-12)
    canta("c#6:6 b5:2 g#5:8 | e6:6 d#6:2 b5:8 | c#6:4 a5:4 f#5:8 | g#5:12 -:4 | e6:6 c#6:2 a5:8 | f#6:6 d#6:2 b5:8 | d#6:4 b5:4 g#5:8 | c6:16",20,CA,'camp',.85,.1)
    tB="g#4+e4:4 c#5+g#4:4 e5+c#5:6 d#5+b4:2 | c#5+a4:8 e5+c#5:4 c#5+a4:4 | b4+g#4:6 e5+b4:2 g#5+e5:8 | f#5+d#5:6 e5:2 d#5+b4:4 b4+f#4:4 | c#5+g#4:4 e5+c#5:4 g#5+e5:6 f#5+d#5:2 | a5+e5:8 g#5+e5:4 e5+c#5:4 | f#5+d5:6 a5+f#5:2 d6+a5:4 a5+f#5:4 | g#5+d#5:12 -:4"
    canta(tB,28,TR,'met',.74,-.2); canta(tB,36,TR,'met',.72,-.2); canta(tB,36,L,'lead',.36,.3)
    mz=P['b'].b*.92+P['c'].b*.6+P['h'].b*.5+rever(P['fer'].b,1.8,.35)*.62+compri(P['bajo'].b,.3,3)*.72+rever(eco(P['camp'].b,s*3,.5,.42),3.2,.5)*.72+rever(P['coro'].b,3.6,.6)*.75+rever(P['pad'].b,2.6,.4)*.55+rever(P['met'].b,2.2,.4)*.84+rever(eco(P['lead'].b,s*3,.3,.2),2.,.35)*.8+rever(P['gtr'].b,.9,.2)*.62
    return remata(mz,nb*B)

def tinta():
    # Tintalba: vals de acordeón de los de verbena, con guitarra de acompañar, contrabajo, silbido y campanitas. 188 negras, re menor y re mayor
    bpm=188; s=60/bpm/4; B=12*s; nb=84; P={k:Pista(nb*B+4) for k in 'gtr con ac ac2 cam sil per cue'.split()}
    Dm,Gm,A7,Bb,F,E7=('d2',"a3 d4 f4"),('g2',"bb3 d4 g4"),('a2',"g3 c#4 e4"),('bb1',"bb3 d4 f4"),('f2',"a3 c4 f4"),('e2',"g#3 d4 e4"); D,Fs,B7,Em,G,Gmm=('d2',"a3 d4 f#4"),('f#2',"a3 c#4 f#4"),('b2',"a3 d#4 f#4"),('e2',"g3 b3 e4"),('g2',"b3 d4 g4"),('g2',"bb3 d4 g4")
    hA=[Dm,Dm,Gm,Gm,A7,A7,Dm,Dm,Bb,F,Gm,Dm,E7,A7,Dm,A7]; hB=[D,D,Fs,B7,Em,A7,D,D,G,Gmm,D,B7,E7,A7,D,A7]
    forma=[('I',Dm),('I',Dm),('I',A7),('I',A7)]+[('A',q) for q in hA]+[('A2',q) for q in hA]+[('B',q) for q in hB]+[('A3',q) for q in hA]+[('B2',q) for q in hB]; cnt={}
    for i,(sec,(r,ch)) in enumerate(forma):
        j=cnt.get(sec,0); cnt[sec]=j+1; t0=i*B; r=nota(r); ch=ac(ch); q=r+7 if j%2 else r; q=q-12 if q>50 else q
        P['con'].pon(bajo_sin(q,3.2*s),t0,.95); (j%4==3) and P['con'].pon(bajo_sin(q+(2 if j%8==3 else -1),1.8*s),t0+8*s,.6)
        P['gtr'].pon(acustica([r+12],3*s),t0,.40,-.3)
        for a,v in((4,.62),(8,.54)): P['gtr'].pon(acustica(ch,1.25*s,a==8),t0+a*s,v,-.3)
        for a,v in((4,.20),(8,.24)): P['per'].pon(caja(1),t0+a*s,v,.15)
        for a in(0,4,8,10): P['per'].pon(pandero(0),t0+a*s,[.10,.16,.14,.08][[0,4,8,10].index(a)],.4)
        if sec!='I': P['per'].pon(bombo(),t0,.30)
        if sec in('B','B2'): P['cue'].pon(cuerdas([m+12 for m in ch],B*.97,.12,.2),t0,.34)
        if j%16==15 or sec=='I' and j==3:
            for a in(4,6,8,9,10,11): P['per'].pon(caja(),t0+a*s,.16+.03*a/2,.1)
        if j==0 and sec!='I': P['per'].pon(plato(0),t0,.30)
    def canta(txt,c,f,pi,v,p=0.,oc=0,cor=.92):
        for a,du,ms in mel_(txt): P[pi].pon(f([m+oc for m in ms],du*s*cor),c*B+a*s,v,p)
    def mel_(txt):
        r=[];t=0
        for co in txt.split('|'):
            for q in co.split(): n,d=q.split(':'); d=float(d); (n!='-') and r.append((t,d,[nota(x) for x in n.split('+')])); t+=d
        return r
    A="a4:2 d5:2 f5:2 e5:2 d5:2 c#5:2 | d5:4 a4:4 f4:4 | g4:2 bb4:2 d5:2 g5:2 f5:2 e5:2 | d5:4 bb4:4 g4:4 | a4:2 c#5:2 e5:2 g5:2 bb5:2 a5:2 | g5:4 e5:4 c#5:4 | d5:2 e5:2 f5:2 a5:2 g5:2 e5:2 | f5:8 d5:4 | bb5:6 a5:2 g5:2 f5:2 | a5:6 g5:2 f5:2 c5:2 | g5:6 f5:2 e5:2 d5:2 | f5:4 d5:4 a4:4 | g#4:2 b4:2 d5:2 e5:2 f5:2 d5:2 | c#5:2 e5:2 g5:2 bb5:2 a5:2 g5:2 | f5:2 e5:2 d5:2 a4:2 f4:2 e4:2 | d4:4 -:4 a4:4"
    A3="d5:1 e5:1 f5:2 a5:2 d6:2 c#6:2 d6:2 | a5:4 f5:2 e5:2 d5:4 | g5:1 a5:1 bb5:2 d6:2 g6:2 f6:2 e6:2 | d6:4 bb5:2 a5:2 g5:4 | a5:2 bb5:1 a5:1 g5:2 e5:2 c#5:2 e5:2 | g5:2 a5:1 g5:1 e5:2 c#5:2 a4:4 | d5:2 f5:2 a5:2 d6:2 e6:2 f6:2 | e6:4 d6:4 a5:4 | bb5:2 d6:2 f6:6 e6:1 d6:1 | c6:2 a5:2 f5:6 g5:1 a5:1 | bb5:2 g5:2 d6:6 c6:1 bb5:1 | a5:4 f5:4 d5:4 | e5:2 g#5:2 b5:2 d6:2 c6:2 b5:2 | c#6:2 a5:2 g5:2 e5:2 c#5:2 e5:2 | d5:2 a5:2 f5:2 d5:2 a4:2 c#5:2 | d5:4 -:8"
    Bm="f#5:8 a5:4 | d6:8 c#6:4 | c#6:6 b5:2 a5:4 | b5:8 f#5:4 | g5:8 b5:4 | e6:6 d6:2 c#6:4 | d6:4 a5:4 f#5:4 | a5:12 | b5:8 d6:4 | bb5:6 a5:2 g5:4 | a5:8 f#5:4 | d#5:4 f#5:4 a5:4 | g#5:6 f#5:2 e5:4 | g5:4 c#6:4 e6:4 | d6:12 | -:12"
    B3="f#5+d5:8 a5+f#5:4 | d6+a5:8 c#6+a5:4 | c#6+a5:6 b5+g5:2 a5+f#5:4 | b5+f#5:8 f#5+d#5:4 | g5+e5:8 b5+g5:4 | e6+c#6:6 d6+b5:2 c#6+a5:4 | d6+a5:4 a5+f#5:4 f#5+d5:4 | a5+f#5:12 | b5+g5:8 d6+b5:4 | bb5+g5:6 a5+f5:2 g5+d5:4 | a5+f#5:8 f#5+d5:4 | d#5+b4:4 f#5+d#5:4 a5+f#5:4 | g#5+e5:6 f#5+d5:2 e5+b4:4 | g5+e5:4 c#6+g5:4 e6+c#6:4 | d6+a5+f#5:12 | -:12"
    AC=lambda ms,d:acordeon(ms,d); CA=lambda ms,d:sum(campana(m,1.2,.6) for m in ms); SI=lambda ms,d:silbido(ms[0],d)
    canta(A,4,AC,'ac',.70,.12); canta(A,20,AC,'ac',.70,.12); canta(A,20,CA,'cam',.42,.35,12); canta(Bm,36,SI,'sil',.50,-.1); canta(B3,36,AC,'ac2',.24,.3,-12); canta(A3,52,AC,'ac',.70,.12); canta(B3,68,AC,'ac',.60,.12); canta(Bm,68,CA,'cam',.36,.35,12); canta(Bm,68,SI,'sil',.30,-.2)
    mz=rever(P['gtr'].b,1.2,.22)*1.05+compri(P['con'].b,.3,3)*.85+rever(P['ac'].b,1.8,.30)*1.0+rever(P['ac2'].b,1.8,.35)*.8+rever(P['cam'].b,2.4,.45)*.7+rever(P['sil'].b,2.4,.45)*.9+rever(P['per'].b,1.1,.2)*.8+rever(P['cue'].b,2.4,.45)*.6
    return remata(mz,nb*B)

# ---------------- la banda de Aokawa: cuerdas de verdad pasadas por un ampli, nada de sintetizador
def ampli(x,g=4.,lo=95,hi=5400,cuerpo=.45):
    """previo, válvula que recorta más por un lado que por otro y altavoz de doce pulgadas"""
    y=bf(x,lo,None,1); y=np.tanh(y*g+.22)-np.tanh(.22); y=bf(y,75,None,1); y=np.tanh(y*1.3); z=bf(y,None,hi,3); return z+cuerpo*bf(z,150,420,1)+.75*bf(z,1900,3900,1)
def rasgueo(ms,d,g=4.,arriba=False,sordo=False,brillo=.62,sep=.009):
    ms=list(ms)[::-1] if arriba else list(ms); n=int((d+.30)*SR); o=np.zeros(n)
    for k,m in enumerate(ms):
        a=int(k*sep*SR*RG.uniform(.7,1.3)); l=max(.08,d+.28-a/SR); x=cuerda(n2f(m+RG.normal(0,.025)),l,brillo*(.45 if sordo else 1),.965 if sordo else .9978,.14); x*=.9**k; q=min(len(x),n-a); o[a:a+q]+=x[:q]
    t=np.arange(n)/SR; o*=np.where(t>d,np.exp(-(t-d)/.045),1); return ampli(o/np.sqrt(len(ms)),g)*.30
def bajo_dedo(m,d):
    """bajo tocado con los dedos: redondo y largo"""
    f=n2f(m); x=cuerda(f,d+.10,.30,.9988,.24); n=len(x); t=np.arange(n)/SR; x=x+.55*np.sin(2*np.pi*f*t)*np.exp(-t/.9)*np.minimum(1,t/.008); x=np.tanh(x*1.25); return bf(x*np.where(t>d,np.exp(-(t-d)/.03),1),34,1500,1)*.80
def frase(L,s16,g=3.2):
    """una línea entera de guitarra que canta: las notas se ligan arrastrando el tono, el vibrato llega tarde. L: [(semicorchea, dura, nota)]"""
    T=max(a+b for a,b,_ in L)*s16+.5; n=int(T*SR); q=np.zeros(n); v=np.zeros(n); vi=np.zeros(n); ant=None
    for a,b,m in L:
        i,j=int(a*s16*SR),min(n,int((a+b)*s16*SR)); t=np.arange(j-i)/SR; liga=ant is not None and abs(ant[1]-a)<.01; de=ant[0] if liga else m-(1.1 if b>=5 else .45); q[i:j]=m+(de-m)*np.exp(-t/(.030 if liga else .045)); e=np.minimum(1,t/.012)*(.72+.28*np.exp(-t/.35))*np.minimum(1,np.maximum(0,(j-i)/SR-t)/.03+(0.55 if any(abs(a2-a-b)<.01 for a2,_,_ in L) else 0)); v[i:j]=e
        k=min(n,j+int(.4*SR)); q[j:k]=m; vi[i:j]=np.clip((t-.22)/.35,0,1)*(.30 if b>=4 else .10); ant=(m,a+b)
    t=np.arange(n)/SR; v=np.convolve(v,np.ones(220)/220,'same'); f=n2f(q+vi*np.sin(2*np.pi*5.3*t+.6*np.sin(.9*t))); x=sierra(f,n)*.55+np.sin(2*np.pi*np.cumsum(f)/SR)*.15+pulso(f*1.0015,n,.3)*.35; x=bf(x,None,3800,1)*v
    y=ampli(x*.75,g*1.5,220,4800,.35); w=bf(y,650,950,1)*.55+bf(y,1050,1500,1)*.35; return (y*.75+w)*.42
@memo
def bombo_v(k=0):
    n=int(.30*SR); t=np.arange(n)/SR; x=np.sin(2*np.pi*np.cumsum(58+70*np.exp(-t/.016))/SR)*np.exp(-t/.085); x+=bf(RG.standard_normal(n),900,4200)*np.exp(-t/.006)*.30; return rever(satura(x,1.3)*.75,.35,.12,3500)
@memo
def caja_v(k=0):
    n=int(.45*SR); t=np.arange(n)/SR; x=(np.sin(2*np.pi*(205+35*np.exp(-t/.012))*t)*.55+np.sin(2*np.pi*342*t)*.22)*np.exp(-t/.075); r=RG.standard_normal(n); x+=bf(r,1500,8500)*np.exp(-t/.085)*.62+bf(r,3000,None)*np.exp(-t/.006)*.35; return rever(satura(x,1.25)*(.8 if not k else .30),.75,.30,5200)
@memo
def ch_v(ab=0,k=0):
    n=int((.42 if ab else .10)*SR); t=np.arange(n)/SR; x=sum(np.sin(2*np.pi*f*t+RG.random()*6) for f in(5230,6110,7340,8420,9510,11200))*.10+RG.standard_normal(n)*.5; return bf(x,5600,None,2)*np.exp(-t/(.17 if ab else .026))*.40
def aokawa():
    # la recta: rock de carretera a 129, en la, con banda entera: dos guitarras, bajo de dedos, órgano y batería de sala. La que canta es una guitarra. Melodía propia
    bpm=129; s=60/bpm/4; B=16*s; P={k:None for k in 'b c h bajo izq der limpia org coro voz'.split()}
    AC={'A':(33,[45,52,57,61,64]),'C':(36,[48,55,60,64]),'D':(38,[50,57,62,66]),'E':(28,[40,47,52,56,59]),'F':(29,[41,48,53,57,60]),'G':(31,[43,50,55,59,62]),'F#m':(30,[42,49,54,57,61]),'Bm':(35,[47,54,59,62])}
    V='A A C D A A F.G A'.split(); Pr='F#m D Bm E'.split(); Co='D E A F#m D E F G'.split(); R_=['A']*4
    forma=[('I',['A','A'])]+[('R',R_),('V',V),('P',Pr),('C',Co),('R2',R_),('V2',V),('P2',Pr),('C2',Co),('S',R_)]
    nb=sum(len(q) for _,q in forma)
    for k in P: P[k]=Pista(nb*B+4)
    MV="-:4 e4:2 e4:2 g4:3 e4:5 | -:2 d4:2 e4:2 d4:2 c#4:2 a3:6 | -:4 g4:2 g4:2 a4:3 g4:5 | -:2 f#4:2 e4:2 d4:2 e4:8 | -:4 a4:2 a4:2 c5:3 a4:5 | -:2 g4:2 a4:2 g4:2 e4:4 c#4:4 | f4:3 g4:3 a4:2 b4:3 a4:3 g4:2 | a4:12 -:4"
    MP="c#5:6 b4:2 a4:8 | -:2 a4:2 b4:2 c#5:2 d5:6 c#5:2 | b4:6 a4:2 f#4:8 | -:2 e4:2 f#4:2 g#4:2 b4:8"
    MC="d5:6 c#5:2 a4:4 f#4:4 | e5:6 d5:2 b4:8 | c#5:3 b4:3 a4:4 -:2 e4:2 a4:2 | c#5:8 b4:4 a4:4 | d5:6 e5:2 f#5:4 d5:4 | e5:8 -:2 d5:2 c#5:2 b4:2 | c5:6 a4:2 f4:4 a4:4 | b4:10 -:6"
    MC3="f#4:6 e4:2 f#4:4 d4:4 | g#4:6 f#4:2 g#4:8 | a4:3 g#4:3 e4:4 -:6 | a4:8 g#4:4 f#4:4 | f#4:6 a4:2 a4:4 f#4:4 | g#4:8 -:2 b4:2 a4:2 g#4:2 | a4:6 f4:2 c4:4 f4:4 | g4:10 -:6"
    MS="-:2 e4:2 g4:1 a4:5 c5:2 a4:4 | -:2 g4:2 a4:1 g4:1 e4:6 d4:2 e4:2 | -:2 e5:4 d5:2 c5:2 a4:6 | g4:2 e4:2 d4:2 c4:1 c#4:1 a3:8"
    hum=lambda q=.0035:RG.normal(0,q); it=0
    def canta(txt,c,pi,v,p,g=3.2,oc=0):
        L=[(a,b,m[0]+oc) for a,b,m in mel(txt)]; gr=[]          # por frases: se corta donde hay silencio
        for q in L: (gr[-1].append(q) if gr and abs(gr[-1][-1][0]+gr[-1][-1][1]-q[0])<.01 else gr.append([q]))
        for G in gr: a0=G[0][0]; P[pi].pon(frase([(a-a0,b,m) for a,b,m in G],s,g),c*B+a0*s+hum(.006),v,p)
    for sec,pr in forma:
        for j,ch in enumerate(pr):
            t0=it*B; fin=j==len(pr)-1; C1,C2=(ch.split('.')*2)[:2]; r1,a1=AC[C1]; r2,a2=AC[C2]; cor=sec[0]=='C'; ver=sec[0]=='V'; rif=sec[0] in 'RS'
            # batería de sala: caja al dos y al cuatro, platos en corcheas
            if sec=='I': bt=[('c',12,.55),('c',13,.5),('c',14,.8),('b',12,.8),('b',14,.8),('c',15,.95)] if j==1 else []
            else:
                bt=[('b',0,1),('c',4,1),('b',10,.85),('c',12,1)]+([('b',8,.9),('b',3,.55)] if cor else [('b',7,.55)] if j%2 else [('b',8,.8)])+[('g',7,.5),('g',15,.4)]
                bt+=[(('H' if cor else 'h'),a,(.95 if a%4==0 else .62)) for a in range(0,16,2)]
                if fin and sec[0]!='S': bt=[q for q in bt if q[1]<8]+[('c',8,.7),('t',9,.7),('t',10,.8),('u',11,.8),('u',12,.9),('w',13,.9),('w',14,1),('c',15,.9),('b',8,.8),('b',12,.9)]
                if j==0: bt.append(('p',0,.9))
            for k,a,v in bt:
                x,pi,q={'b':(bombo_v(),'b',0),'c':(caja_v(),'c',0),'g':(caja_v(1),'c',0),'h':(ch_v(),'h',.3),'H':(ch_v(1),'h',.3),'p':(plato(1),'h',-.3),'t':(tom(175),'c',0),'u':(tom(128),'c',0),'w':(tom(92),'c',0)}[k]; P[pi].pon(x,t0+a*s+hum(),v*RG.uniform(.92,1.05)*{'h':.8,'H':.62,'p':.42,'t':.6,'u':.65,'w':.7}.get(k,1),q)
            # bajo de dedos: largo, con un paso hacia el acorde que viene
            if sec=='I': P['bajo'].pon(bajo_dedo(33,B*.95),t0,.5) if j==0 else None
            else:
                sg=AC[(pr[j+1] if not fin else 'A').split('.')[0]][0]; pa=sg+(-1 if sg>r2 else 1)
                bl=[(0,3.6,r1),(4,3.5,r1),(8,1.8,r2),(10,3.6,r2+(7 if C1==C2 and j%2 else 0)),(14,1.8,pa)] if not cor else [(0,1.8,r1),(2,1.8,r1),(4,1.8,r1),(6,1.8,r1),(8,1.8,r1),(10,1.8,r1+7),(12,1.8,r1),(14,1.8,pa)]
                if rif: bl=[(0,3.6,33),(4,1.8,33),(6,3.4,33),(10,1.8,40),(12,1.8,36),(14,1.8,37)]
                for a,b,m in bl: P['bajo'].pon(bajo_dedo(m if m>=28 else m+12,b*s),t0+a*s+hum(),.95)
            # guitarras
            if sec=='I' and j==0: P['izq'].pon(rasgueo([45,52,57,61,64],2*B*.92,5.,sep=.03),t0,1.,-.35); P['der'].pon(rasgueo([57,64,69,73],2*B*.92,3.,sep=.05),t0+.12,.6,.5)
            if rif:
                for k,(a,b,ms) in enumerate(((0,1.9,(45,52)),(2,1.9,(45,52)),(4,1.9,(45,54)),(6,1.,(45,52)),(8,2.8,(45,55)),(11,1.,(45,54)),(12,1.9,(45,52)),(14,.95,(48,)),(15,.95,(49,)))): 
                    for pi,q in(('izq',-.62),('der',.62)): P[pi].pon(rasgueo(ms,b*s*.95,5.2),t0+a*s+hum(),.86,q)
            elif cor:
                for a,b,up in((0,3.7,0),(4,1.8,0),(6,1.8,1),(8,3.7,0),(12,1.8,0),(14,1.7,1)): P['izq'].pon(rasgueo(a1,b*s,4.6,up),t0+a*s+hum(),.78,-.62); P['der'].pon(rasgueo([m+12 for m in a1[-3:]],b*s,3.2,up),t0+a*s+hum(),.52,.62)
            elif ver:
                for a in(0,2,4,6,8,10,12,14): P['izq'].pon(rasgueo((a1 if a<8 else a2)[:2],s*1.5,4.2,sordo=a%4!=0),t0+a*s+hum(),.70,-.55)
                for a,b in((3,2.6),(6,1.),(11,2.6),(14,1.2)): P['der'].pon(rasgueo((a1 if a<8 else a2)[-3:],b*s,1.7,brillo=.8),t0+a*s+hum(),.55,.55)
            elif sec!='I':
                P['izq'].pon(rasgueo(a1,B*.96,4.2,sep=.016),t0+hum(),.80,-.55)
                for k in range(8): P['der'].pon(rasgueo([a1[[1,2,3,2,3,2,3,1][k]%len(a1)]+12],s*3.2,1.5,brillo=.85),t0+k*2*s+hum(),.42,.5)
            if cor or sec[0]=='P': P['org'].pon(organo([m+12 for m in a1[1:4]],B*.98),t0,.55 if cor else .40)
            elif sec in('R2','S','V2'): [P['org'].pon(organo([m+12 for m in q[1:4]],B*.48),t0+k*B/2,.26) for k,q in enumerate((a1,a2))]
            if cor: P['coro'].pon(coro_voz([m+12 for m in a1[-3:]],B*.95,'a' if j%2 else 'o',.10,.2),t0,.55)
            it+=1
    pos={}; c=0
    for sec,pr in forma: pos[sec]=c; c+=len(pr)
    for q in('V','V2'): canta(MV,pos[q],'voz',.98,.04)
    for q in('P','P2'): canta(MP,pos[q],'voz',1.,.04)
    for q in('C','C2'): canta(MC,pos[q],'voz',1.02,-.05); canta(MC3,pos[q],'voz',.50,.35,2.4)
    canta(MS,pos['R2'],'voz',.85,.1,4.2); canta(MS,pos['S'],'voz',.95,.1,4.6)
    mz=P['b'].b*1.15+P['c'].b*.98+P['h'].b*1.05+compri(P['bajo'].b,.30,3.5)*2.15+rever(P['izq'].b,.9,.14)*1.0+rever(P['der'].b,.9,.16)*.95+rever(P['org'].b,1.4,.22)*.62+rever(P['coro'].b,2.,.40)*.50+rever(eco(P['voz'].b,s*3,.28,.16,3000),1.5,.20,4800)*1.45
    F=np.fft.rfftfreq(len(mz),1/SR); G=10**(np.interp(np.log2(np.maximum(F,20)),np.log2([25,45,90,180,350,700,1400,2800,5600,11000,18000]),[-7,-3,4,4,-3.5,-4,-1.5,-.5,3.5,7.5,6])/20)          # reparto de graves y agudos de un disco de rock
    mz=np.stack([np.fft.irfft(np.fft.rfft(mz[:,c])*G,len(mz)) for c in(0,1)],1)
    return remata(mz,nb*B)

def medianoche():
    # carretera a oscuras: guitarra con trémolo, bajo que no para, escobillas y toms, piano eléctrico y un silbido lejano. 132 pulsos, mi menor
    bpm=132; s=60/bpm/4; B=16*s; nb=44; P={k:Pista(nb*B+6) for k in 'b c h t bajo sub twa gtr rho camp sil coro pad'.split()}
    pA=[('e2',"g3 b3 d4 f#4"),('e2',"g3 b3 d4 f#4"),('c2',"g3 b3 c4 e4"),('b1',"f#3 a3 d#4 g4"),('e2',"g3 b3 d4 f#4"),('g2',"g3 b3 d4 a4"),('a2',"g3 a3 c4 e4"),('b1',"f#3 a3 d#4 a4")]
    pB=[('a2',"g3 c4 e4 b4"),('a2',"g3 c4 e4 b4"),('e2',"g3 b3 d4 f#4"),('e2',"g3 b3 d4 f#4"),('f2',"a3 c4 e4 g4"),('c2',"g3 b3 c4 e4"),('f#2',"a3 c4 e4 g4"),('b1',"a3 b3 d#4 f#4")]
    forma=['I']*4+['A']*8+['A2']*8+['B']*8+['C']*8+['A3']*8; cnt={}
    for i,sec in enumerate(forma):
        j=cnt.get(sec,0); cnt[sec]=j+1; t0=i*B; r,ch=(pB if sec=='B' else pA)[j%8]; r=nota(r); ch=ac(ch); fin=j==7 or sec=='I' and j==3
        # batería: bombo a galope, caja seca en el 2 y el 4, toms de ultratumba
        if sec=='I': d={'h':"x.-.x.-.x.-.x.-.",'b':"x.....x.x......." if j>1 else "x.......x......."}
        elif sec=='C': d={'b':"x.....x.x.......",'w':"....x.......x..x",'u':"......x...x.....",'r':"x...x...x...x..."}
        elif sec=='B': d={'b':"x..x..x.x..x..x.",'c':"....x.......x...",'r':"x-o-x-o-x-o-x-o-"}
        else: d={'b':"x.....x.x.x.....",'c':"....x..'.'..x..'",'h':"x-o-x-o-x-o-x-ox" if sec!='A' else "x.o.x.o.x.o.x.o.",'m':"..-...-...-...-."}
        if fin: d={'b':"x.....x.x...x...",'t':"....xx..........",'u':"......xx..x.....",'w':"...........xx.xx",'c':"............x.xx" if sec!='I' else "................"}
        if j==0 and sec!='I': d=dict(d); d['p']="x..............."
        bateria(P,t0,B,s,d,1)
        # bajo de carretera: corcheas a la tónica, quinta y sensible
        lin=[0,0,0,7,0,0,10,7] if sec!='B' else [0,0,7,0,12,0,7,3]
        if fin: lin=[0,0,7,7,10,10,11,11]
        for k,iv in enumerate(lin):
            if sec=='I' and j<2 and k%4: continue
            P['bajo'].pon(bajo_slap((r if r>=33 else r+12)+iv,s*1.8,False),t0+k*2*s,.82 if k%2==0 else .62)
        P['sub'].pon(bajo_sin(r if r>=28 else r+12,B*.95),t0,.45)
        # piano eléctrico a contratiempo y colchón
        if sec!='I' or j>1:
            for a,b in ((3,2.4),(6,1.6),(11,2.4)) if sec!='C' else ((0,14),): P['rho'].pon(rhodes(ch,b*s),t0+a*s,.50 if sec!='C' else .62)
        P['pad'].pon(supersierra([m-12 for m in ch[:3]],B*.98,300 if sec!='A3' else 520,900 if sec!='A3' else 1600,.9,.3,.4),t0,.42)
        # guitarra que rasca a lo lejos
        if sec in('A2','B','A3'):
            for a in ((2,6,10,14) if sec!='B' else (2,5,8,11,14)): P['gtr'].pon(twang(ch[1+(a//4)%3]+12,s*1.5),t0+a*s,.24,.6 if a%4 else -.6)
        if sec in('I','C') or sec=='A3' and j%2:
            for a,k in ((0,2),(3,1),(6,3),(10,2),(13,0)): P['camp'].pon(campana(ch[k]+24,1.5,.5),t0+a*s,.30,.6*np.sin(a+j))
        if sec in('C','A3'): P['coro'].pon(coro_voz([m+(0 if sec=='C' else 12) for m in ch[-3:]],B*.97,'o'),t0,.62 if sec=='C' else .42)
    def canta(txt,c,f,pi,v,p=0.,oc=0):
        for a,du,ms in mel(txt):
            for z,m in enumerate(ms): P[pi].pon(f(m+oc,du*s*.96),c*B+a*s,v*(1 if z==0 else .75),p)
    TW=lambda m,d:twang(m,max(d,.5)); SI=lambda m,d:silbido(m,d)
    tA="e4:3 g4:1 b4:8 a4:2 g4:2 | f#4:3 g4:1 e4:12 | e4:3 g4:1 c5:6 b4:2 g4:4 | f#4:4 d#4:4 b3:8 | e4:3 g4:1 b4:6 d5:2 e5:4 | d5:3 b4:1 g4:8 a4:4 | c5:4 b4:4 a4:4 g4:4 | f#4:6 a4:2 d#4:8"
    tB="e5:6 d5:2 c5:4 b4:4 | c5:3 b4:1 a4:12 | b4:6 a4:2 g4:4 f#4:4 | g4:3 f#4:1 e4:12 | a4:4 c5:4 e5:4 g5:4 | f#5:4 e5:4 c5:8 | e5:3 c5:1 a4:4 c5:4 e5:4 | d#5:6 f#5:2 b4:8"
    tC="b5:8 -:4 a5:4 | g5:12 -:4 | e5:8 g5:8 | f#5:12 -:4 | b5:8 -:4 d6:4 | b5:12 -:4 | c6:6 b5:2 a5:8 | b5:14 -:2"
    canta(tA,4,TW,'twa',.95,-.12); canta(tA,12,TW,'twa',.95,-.12); canta(tA,12,TW,'twa',.42,.4,-12)
    canta(tB,20,TW,'twa',1.0,-.1); canta(tC,28,SI,'sil',.60,.15); canta(tA,36,TW,'twa',.95,-.12); canta(tA,36,SI,'sil',.34,.3,12)
    n=len(P['twa'].b); tr=(1-.42*(.5+.5*np.sin(2*np.pi*(bpm/60*2)*np.arange(n)/SR)))[:,None]          # el trémolo del amplificador
    mz=P['b'].b*.98+P['c'].b*.62+P['h'].b*.52+rever(P['t'].b,1.8,.3)*.6+compri(P['bajo'].b,.3,3.5)*.86+P['sub'].b*.5+rever(eco(P['twa'].b*tr,s*3,.30,.22),2.4,.34)*1.15+rever(P['gtr'].b*tr,2.,.35)*.7+rever(P['rho'].b,1.6,.25)*.62+rever(eco(P['camp'].b,s*3,.5,.4),3.4,.5)*.6+rever(eco(P['sil'].b,s*4,.35,.25),3.4,.5)*.72+rever(P['coro'].b,3.6,.6)*.7+rever(P['pad'].b,2.6,.4)*.5
    return remata(mz,nb*B)

def dakar():
    # caravana a toda máquina: blues del desierto a doce por ocho, guitarras eléctricas que se contestan, palmas, tambores de mano, bajo hipnótico y coro. 138 pulsos, la menor pentatónica
    bpm=138; s=60/bpm/3; B=12*s; nb=48; P={k:Pista(nb*B+5) for k in 'b c h perc bajo gtr gt2 twa coro pad'.split()}
    pA=[('a2',"a3 e4 a4"),('a2',"a3 e4 g4"),('a2',"a3 d4 a4"),('g2',"g3 d4 g4"),('a2',"a3 e4 a4"),('c3',"g3 c4 e4"),('d3',"a3 d4 a4"),('e2',"g3 b3 e4")]
    pB=[('f2',"a3 c4 f4"),('g2',"g3 d4 b4"),('a2',"a3 e4 c5"),('a2',"a3 e4 a4"),('f2',"a3 c4 f4"),('g2',"g3 d4 b4"),('e2',"g#3 b3 e4"),('e2',"g#3 d4 e4")]
    forma=['I']*4+['A']*8+['A2']*8+['B']*8+['C']*8+['A3']*8+['O']*4; cnt={}
    for i,sec in enumerate(forma):
        j=cnt.get(sec,0); cnt[sec]=j+1; t0=i*B; r,ch=(pB if sec=='B' else pA)[j%8]; r=nota(r); ch=ac(ch); fin=j%8==7 or (sec in 'IO' and j==3)
        # el paso del camello: dum · ta dum · ta, y palmas cruzadas de tres contra dos
        for a,k,v in((0,0,1),(2,1,.6),(3,2,.4),(5,1,.75),(6,0,.9),(8,1,.6),(9,1,.45),(10,2,.4),(11,1,.8)): P['perc'].pon(darbuka(k),t0+a*s,v*.60,.35)
        for a in(3,9) if sec in 'IC' else (3,7,9): P['perc'].pon(palma(),t0+a*s,.55,-.4); P['perc'].pon(palma(),t0+a*s+.013,.38,.45); P['perc'].pon(palma(),t0+a*s+.021,.22,.1)
        for a in range(12): P['perc'].pon(pandero(a%6==3),t0+a*s,.34 if a%3==0 else .17,-.5)
        if sec!='I' or j>1:
            if sec=='C': d={'b':"x.....x.....",'w':"..x..x..x..x",'u':"...x.....x.."}
            elif sec=='B': d={'b':"x..x..x..x..",'c':"...x.....x..",'r':"x.ox.ox.ox.o"}
            else: d={'b':"x....xx....x" if sec!='I' else "x.....x.....",'c':"...x.....x.." if sec!='I' else "............",'h':"x.ox.ox.ox.o"}
            if fin: d={'b':"x..x..x..x..",'c':"...x....xxxx",'t':"......xx....",'u':"........xx..",'w':"..........xx"}
            if j==0 and sec!='I': d=dict(d); d['p']="x..........."
            bateria(P,t0,B,s,d,1)
        # bajo que da vueltas
        for a,iv in((0,0),(2,0),(3,7),(5,10),(6,12),(8,10),(9,7),(11,3)) if not fin else ((0,0),(3,3),(6,5),(9,7),(11,10)):
            if sec=='I' and j<1: continue
            P['bajo'].pon(bajo_dedo((r if r>=33 else r+12)+iv-(12 if r+iv>52 else 0),s*1.7),t0+a*s,.80 if a%3==0 else .60)
        # guitarra que rasca el arpegio sin parar, y otra que contesta por el otro lado
        for a,k in((0,0),(1,1),(2,2),(4,1),(5,2),(6,0),(7,1),(8,2),(10,1),(11,2)): P['gtr'].pon(twang(ch[k],s*1.6),t0+a*s,.34 if a%3 else .46,-.55)
        if sec in('A2','B','A3'):
            for a in(0,3,5,6,9,11): P['gt2'].pon(rasgueo([ch[0]-12,ch[0]-5,ch[0]],s*(1.4 if a in(3,9) else .9),3.2,a%2==1,a in(5,11)),t0+a*s,.30 if sec!='A3' else .38,.55)
        if sec in('B','C','A3'): P['pad'].pon(supersierra([m-12 for m in ch],B*.98,320,1000,.9,.3,.4),t0,.30)
    def canta(txt,comp,f,pi,v,p=0.,oc=0):
        for a,du,ms in mel(txt.replace('|','')):
            for z,m in enumerate(ms): P[pi].pon(f(m+oc,du*s*.95),comp*B+a*s,v*(1 if z==0 else .8),p)
    TW=lambda m,d:twang(m,max(d,.32))
    r1="a4:2 c5:1 d5:2 c5:1 a4:3 g4:3 | a4:2 c5:1 d5:2 e5:1 d5:3 c5:3 | e5:2 g5:1 e5:2 d5:1 c5:2 d5:1 a4:3 | g4:2 a4:1 c5:2 a4:1 g4:6 | a4:2 c5:1 d5:2 c5:1 a4:3 g4:3 | c5:2 d5:1 e5:3 g5:2 e5:1 d5:3 | d5:2 e5:1 d5:2 c5:1 a4:3 d5:3 | e5:3 d5:2 b4:1 g4:3 e4:3"
    r2="a5:3 g5:2 e5:1 g5:3 e5:3 | d5:2 e5:1 g5:3 a5:6 | c6:3 a5:2 g5:1 a5:3 e5:3 | g5:2 e5:1 d5:3 g4:6 | a5:3 c6:2 a5:1 g5:3 e5:3 | g5:2 a5:1 c6:3 e6:3 d6:3 | d6:2 c6:1 a5:3 d5:3 e5:3 | g5:3 e5:3 b4:3 d5:3"
    r3="c6:6 a5:6 | b5:3 d6:3 g5:6 | e6:6 c6:3 a5:3 | a5:12 | c6:3 d6:3 f6:6 | d6:3 b5:3 g5:6 | e6:4 d6:2 b5:3 g#5:3 | e5:12"
    canta(r1,4,TW,'twa',.95,-.05); canta(r1,12,TW,'twa',.95,-.05); canta(r2,12,TW,'twa',.42,.45); canta(r3,20,TW,'twa',1.0,.05); canta(r1,28,TW,'twa',.60,-.3); canta(r2,36,TW,'twa',1.0,0.); canta(r1,36,TW,'twa',.42,-.5)
    # el coro llama y contesta
    voz=lambda q,d:coro_voz([q,q+12],d,'a')
    lla="a3:3 c4:3 d4:3 e4:3 | d4:6 c4:3 a3:3 | -:12 | g3:3 a3:3 c4:3 a3:3 | a3:3 c4:3 d4:3 e4:3 | g4:6 e4:6 | d4:3 e4:3 d4:3 c4:3 | b3:6 g3:3 e3:3"
    canta(lla,28,voz,'coro',.85,0.); canta(lla,36,voz,'coro',.50,0.); canta("a3:12 | -:12 | a3:6 c4:6 | g3:12",0,voz,'coro',.55,0.); canta("a3:3 c4:3 d4:3 e4:3 | d4:6 a3:6 | a3:3 c4:3 d4:3 c4:3 | a3:12",44,voz,'coro',.8,0.)
    mz=P['b'].b*.95+P['c'].b*.62+P['h'].b*.46+rever(P['perc'].b,.9,.18)*.95+compri(P['bajo'].b,.3,3.5)*.88+rever(P['gtr'].b,1.1,.20)*.80+rever(P['gt2'].b,1.0,.18)*.62+rever(eco(P['twa'].b,s*3,.30,.24),1.8,.28)*1.12+rever(P['coro'].b,2.6,.42)*.85+rever(P['pad'].b,2.6,.4)*.42
    return remata(mz,nb*B)

def camino():
    # carretera vacía al atardecer: guitarra acústica que pasea, eléctrica con eco que canta poco, bajo largo, silbido y escobillas. 84 pulsos, re dórico
    bpm=84; s=60/bpm/4; B=16*s; nb=40; P={k:Pista(nb*B+6) for k in 'ac bajo twa sil perc pad arm'.split()}; r=np.random.default_rng(12)
    pr={'A':[('d2',"d3 a3 f4"),('d2',"d3 a3 e4"),('g2',"g3 d4 b4"),('g2',"g3 d4 a4"),('d2',"d3 a3 f4"),('c2',"c3 g3 e4"),('g2',"g3 b3 d4"),('d2',"d3 a3 f4")],
        'B':[('a#1',"f3 a#3 d4"),('f2',"f3 c4 a4"),('c2',"e3 g3 c4"),('d2',"f3 a3 d4"),('a#1',"f3 a#3 d4"),('f2',"a3 c4 f4"),('g2',"g3 b3 d4"),('a1',"e3 a3 c#4")]}
    forma=['I']*4+['A']*8+['A2']*8+['B']*8+['A3']*8+['O']*4; cnt={}
    for i,sec in enumerate(forma):
        j=cnt.get(sec,0); cnt[sec]=j+1; t0=i*B; ra,ch=pr['B' if sec=='B' else 'A'][j%8]; ra=nota(ra); ch=ac(ch)
        # el paseo: bajo de pulgar y arpegio
        for a,k in ((0,0),(3,1),(6,2),(8,0),(10,1),(12,2),(14,1)):
            P['ac'].pon(acustica([ch[k]],s*5.5),t0+a*s+r.uniform(-.006,.006),(.80 if a%8==0 else .52)*r.uniform(.9,1.06),-.18)
        if a:=(sec not in 'IO') and j%2==1: P['ac'].pon(acustica(ch,s*6,False,.03),t0+8*s,.42,.22)
        if sec!='I' or j>1:
            for a,iv,d in ((0,0,7),(7,7,2),(10,0,4),(14,10 if j%4==3 else 7,2)): P['bajo'].pon(bajo_dedo((ra if ra>=33 else ra+12)+iv-(12 if ra+iv>50 else 0),s*d),t0+a*s,.72 if a==0 else .5)
        if sec in ('A2','B','A3'):
            for a in range(16):
                P['perc'].pon(pandero(0),t0+a*s,(.16 if a%4==2 else .07)*r.uniform(.8,1.1),.35)
            for a,v in ((0,.5),(10,.34)): P['perc'].pon(taiko(58),t0+a*s,v*.6,0.)
            for a in (4,12): P['perc'].pon(charles(1),t0+a*s,.10,-.25)
        if sec in ('B','A3','O'): P['pad'].pon(cuerdas([m for m in ch],B*1.02,.5,.6),t0,.26)
    def canta(txt,comp,f,pi,v,p=0.,oc=0):
        for a,du,ms in mel(txt.replace('|','')):
            for m in ms: P[pi].pon(f(m+oc,du*s*.97),comp*B+a*s,v,p)
    TW=lambda m,d:twang(m,max(d,.5))
    m1="-:4 a4:4 d5:6 c5:2 | a4:10 -:6 | -:4 b4:4 d5:4 e5:4 | d5:8 b4:4 g4:4 | a4:4 d5:4 f5:6 e5:2 | c5:6 d5:2 e5:4 g4:4 | b4:8 a4:4 g4:4 | a4:12 -:4"
    m2="d5:8 f5:4 d5:4 | c5:8 a4:4 c5:4 | e5:6 d5:2 c5:4 g4:4 | a4:12 -:4 | d5:8 f5:4 g5:4 | a5:8 f5:4 c5:4 | b4:4 d5:4 g5:4 f5:4 | e5:10 -:6"
    canta(m1,4,TW,'twa',.80,.12); canta(m1,12,TW,'twa',.86,.12); canta(m2,20,TW,'twa',.74,.12); canta(m2,20,silbido,'sil',.40,-.28,12); canta(m1,28,silbido,'sil',.52,-.18,12); canta(m1,28,TW,'twa',.46,.35,-12)
    canta("-:4 a4:4 d5:8 | -:16 | -:4 a4:4 d5:6 c5:2 | a4:16",36,TW,'twa',.62,.12)
    mz=rever(P['ac'].b,1.5,.22)*1.0+compri(P['bajo'].b,.3,3.)*.78+rever(eco(P['twa'].b,s*6,.36,.34),2.6,.36)*.92+rever(P['sil'].b,2.8,.42)*.62+rever(P['perc'].b,1.3,.25)*.8+rever(P['pad'].b,2.6,.4)*.55
    return remata(mz,nb*B)

T={'camino':camino,'dakar':dakar,'medianoche':medianoche,'aokawa':aokawa,'abismo':abismo,'neon':neon,'desierto':desierto,'taller':taller,'piedra':piedra,'valle':valle,'costa':costa,'tinta':tinta}
if __name__=='__main__':
    for k in (sys.argv[1:] or T):
        y=T[k](); guarda('m_'+k,y,4); np.save('/tmp/aud/%s.npy'%k,y.astype(np.float32))
