#!/usr/bin/env python3
"""Dónde va cada cosa. Deja todas las piezas (piezas.bin), los sitios por trozos de 200 m, lo que choca y las sombras pintadas."""
import numpy as np, math, json
import obra as O, suelo as S
from obra import W,WS,fr,suelo_en,isla,en,M,LAR,PT,IZ,OFF,ZW,zi,N,costa,LIM,C,F,fbm,ss,V
from piezas import PZ
import edificios
r=np.random.default_rng(77); SI={}; DURO=[]; SOM=[]
TR=100.0
def pon(nom,s,l,giro=0.,e=1.,tin=(1,1,1),dy=0.,pos=None,duro=0.,som=None,ey=1.,az=None):
    """giro respecto a la carretera (0 = mirando hacia delante; pi/2 = hacia la izquierda)"""
    q=WS(s,l,dy) if pos is None else np.asarray(pos,float); yaw=(fr(s)[3]+giro) if az is None else az; k=int((s%LAR)//TR)
    # pocas variantes por trozo: menos cosas distintas que dibujar
    b=nom.rstrip('0123456789'); nv={'palma':3,'pino':3,'arbol':3,'coche':3,'velero':2}.get(b,0)
    if nv: nom=f'{b}{(k*7+int(k/3))%nv}'
    if b=='mata': nom={'0':f'mata{[0,4][k%2]}','4':f'mata{[0,4][k%2]}','1':f'mata{[1,2][k%2]}','2':f'mata{[1,2][k%2]}'}.get(nom[-1],nom)
    if b=='roca': nom={'0':'roca0','1':'roca0','4':'roca0','2':'roca2','3':'roca2'}[nom[-1]] if k%2 else {'0':'roca4','1':'roca4','4':'roca4','2':'roca3','3':'roca3'}[nom[-1]]
    if b=='torre': nom=f'torre{([0,1,5,3] if (k//2)%2 else [2,1,4,0])[int(nom[-1])%4]}'
    if b=='casa': nom=f'casa{([0,1] if (k//2)%2 else [2,3])[int(nom[-1])%2]}'
    if b=='cactus': nom=f'cactus{[0,2,1][k%3] if nom[-1]!="1" else 1}'
    if nom+'_l' not in PZ: k=k//2*2          # lo que no tiene versión de lejos, en trozos el doble de largos
    SI.setdefault((k,nom),[]).append((q[0],q[1],q[2],yaw,e,ey,*tin,r.random()))
    if duro>0: DURO.append((q[0],q[2],duro))
    if som: SOM.append((som,q[0],q[1],q[2],yaw,e,k))
    return q
COL=[(.93,.16,.12),(.98,.72,.08),(.06,.46,.80),(.05,.62,.56),(.95,.36,.10),(.90,.18,.46),(.40,.24,.70),(.98,.95,.90)]
col=lambda:COL[r.integers(len(COL))]
libre=lambda s:all(abs((s-q+LAR/2)%LAR-LAR/2)>9 for q in PORT)
PORT=[60.,M['arco'][0]+130,M['molinos'][0]+235,LAR-45]+[float(F.zin[z])+(40 if z!=2 else 20) for z in range(1,8)]
def palmera(s,l,e=None,duro=.42):
    k=r.integers(3); e=e or r.uniform(.92,1.18); a=r.uniform(0,6.28); pon(f'palma{k}',s,l,a,e,duro=duro,som=f'palma{k}'); 
# -------------------------------------------------------- playa y ciudad: paseo, arena y mar
def paseo(s0,s1,ciudad=False):
    s=s0; i=0
    while s<s1:
        if libre(s):
            palmera(s,16.6 if not ciudad else 17.6); palmera(s+4,-15.4 if not ciudad else -14.6)
            if i%2==0: pon('farola',s+9,13.6,math.pi/2,duro=.3); pon('farola',s+9,-13.4,math.pi/2,duro=.3)
            if i%3==1: pon('banco',s+9,19.3,math.pi/2)
            if i%4==2: pon('macetero',s+12,14.6 if not ciudad else 15,0,duro=.95); pon('macetero',s+12,-18.5,0,duro=.95)
        s+=18; i+=1
def arena(s0,s1):
    s=s0
    while s<s1:
        sh=costa[int(s/5)%N]
        for l in np.arange(25,sh-7,5.2):
            if r.random()<.60:
                ss_,ll=s+r.uniform(-2.4,2.4),l+r.uniform(-1.4,1.4); c=col(); g=math.pi/2+r.uniform(-.25,.25); pon('sombrilla',ss_,ll,r.uniform(0,6),1.05,c,som='sombrilla')
                q=r.random()
                if q<.5: pon('tumbona',ss_+1.3,ll+.5,g,1.,c); pon('tumbona',ss_-1.3,ll+.5,g,1.,c)
                elif q<.85: pon('toalla',ss_+1.2,ll+.4,g,1.,col()); r.random()<.5 and pon('toalla',ss_-1.1,ll+.3,g,1.,col())
                if r.random()<.42: pon('gente',ss_+r.uniform(-2,2),ll+2.2,r.uniform(0,6.28),r.uniform(.92,1.05),col())
        if r.random()<.55: pon('gente',s,sh-r.uniform(1,4),r.uniform(0,6),r.uniform(.8,1.05),col())
        if r.random()<.25: pon('gente',s,sh+r.uniform(1.5,5),r.uniform(0,6),1.,col(),dy=.0)
        s+=6.4
    for s in np.arange(s0+60,s1-20,230): sh=costa[int(s/5)%N]; pon('socorrista',s,sh-13,math.pi/2,duro=1.6)
    for s in np.arange(s0+130,s1-30,330): pon('chiringuito',s,30,-math.pi/2,duro=4.6); pon('tablas',s+13,30,math.pi/2,1.1)
    for s in np.arange(s0+20,s1,150): pon('tablas',s,25,math.pi/2,1.1)
    for s in np.arange(s0+95,s1-30,260): pon('helados',s,18.6,-math.pi/2 if False else math.pi/2*-1,duro=1.7)
def mar(s0,s1,n,cerca=30):
    for _ in range(n):
        s=r.uniform(s0,s1); sh=costa[int(s/5)%N] if not (M['puente'][0]<s<M['puente'][1]) else 40; l=sh+r.uniform(cerca,cerca+420); q=W(s,l); q[1]=-.15; t=r.random()
        if t<.55: pon(f'velero{r.integers(2)}',s,l,r.uniform(0,6.28),r.uniform(.9,1.5),pos=q)
        elif t<.8: pon('barca',s,l,r.uniform(0,6.28),1.2,col(),pos=q)
        else: pon('boya',s,min(l,sh+60),0,1.,pos=np.array([*W(s,min(l,sh+60))[:1],-.1,W(s,min(l,sh+60))[2]]))
def playa():
    a,b=0,float(F.zin[1]); paseo(-0+12,b); arena(20,b); 
    for s in np.arange(10,b,7.5):          # el lado de tierra: seto, flores, árboles y bungalós
        if abs(s-94)<26 or abs(s-38)<26 or s<100: 
            if 5<s<105: continue
        pon(f'mata{r.choice([0,1,2,4])}',s,-24.6+r.uniform(-.5,.5),r.uniform(0,6),r.uniform(1.1,1.7))
        for _ in range(2):
            l=-r.uniform(30,105); q=r.random()
            if q<.45: palmera(s+r.uniform(-4,4),l,duro=0)
            elif q<.80: pon(f'arbol{r.integers(3)}',s+r.uniform(-4,4),l,r.uniform(0,6),r.uniform(.8,1.3),som='arbol')
            else: pon(f'mata{r.integers(3)}',s,l,0,r.uniform(1.4,2.4))
    for s in np.arange(150,b-60,74): pon(r.choice(['tienda0','tienda1']),s,-36,math.pi/2,1.,[(1,.88,.70),(.80,.93,.95),(1,.80,.76),(.98,.96,.90),(.86,.94,.78)][r.integers(5)])
    for s in np.arange(210,b-60,155): pon('cartel',s,-25.5,math.pi*1.0+.32,1.0)
    for s in(300,560,830,1100,1330): pon(r.choice(['torre5','torre4','torre0']),s,-r.uniform(75,110),math.pi/2,r.uniform(.8,1.),(1,.97,.92))
def ciudad():
    a,b=float(F.zin[1]),float(F.zin[2]); paseo(a+8,b-10,True); arena(a+30,b-70)
    TI=[(1,1,1),(1,.93,.82),(.93,.97,1),(1,.88,.80),(.86,.93,.96),(1,.96,.86),(.98,.84,.74)]
    s=a+18
    while s<b-40:          # primera línea: tiendas y hoteles bajos
        t=r.choice(['tienda0','tienda1','tienda0']); pon(t,s,-23.2,math.pi/2,1.,TI[r.integers(7)]); s+=r.choice([14.6,14.6,17])
    for l0,dx in((-52,42),(-104,50),(-165,58),(-240,66),(-330,80)):
        s=a+20+r.uniform(0,20)
        while s<b-20: pon(r.choice(['torre0','torre1','torre2','torre3','torre5','torre4','torre1','torre0']),s,l0-r.uniform(0,14),math.pi/2*(1 if r.random()<.75 else 0),r.uniform(.78,1.12),TI[r.integers(7)],ey=r.uniform(.8,1.45) if l0<-60 else r.uniform(.7,1.0)); s+=dx*r.uniform(.85,1.25)
    for s in np.arange(a+30,b-30,15.5): r.random()<.62 and pon(f'coche{r.integers(3)}',s,-18.6 if r.random()<.0 else -16.9,0,1.,col(),duro=1.5)
    for s in np.arange(a+70,b-60,190): pon('cartel',s,-24.5,math.pi+.3,1.)
# -------------------------------------------------------- desierto
def desierto():
    a,b=float(F.zin[3]),float(F.zin[4])
    for s in np.arange(a+10,b-10,5.5):
        of=OFF[int(s/5)%N]
        for _ in range(2):
            sg=1 if r.random()<.42 else -1; m=of+15.5; mx=(costa[int(s/5)%N]-9) if sg>0 else 104
            if mx<m+1: continue
            l=sg*r.uniform(m,mx)
            q=r.random(); e=r.uniform(.8,1.35)
            if q<.26: k=r.integers(3); pon(f'cactus{k}',s,l,r.uniform(0,6),e,duro=.5 if abs(l)<62 else 0,som='cactus')
            elif q<.38: pon('chumbera',s,l,r.uniform(0,6),e*1.1)
            elif q<.62: pon('mata3',s,l,r.uniform(0,6),e*1.2)
            elif q<.86: e=r.uniform(.4,1.6); pon(r.choice(['roca2','roca3']),s,l,r.uniform(0,6),e)
            elif abs(l)>of+24: e=r.uniform(2.2,4.2); pon(r.choice(['roca2','roca3']),s,l,r.uniform(0,6),e,duro=e*.8)
        if of>17 and r.random()<.5: pon('cactus1',s,r.uniform(-1,1)*(of-17),r.uniform(0,6),.9)
    for s in np.arange(a+150,b-60,430): pon('cartel',s,-22.5-OFF[int(s/5)%N],math.pi+.3,1.)
# -------------------------------------------------------- montaña
def montana():
    a,b=float(F.zin[4]),float(F.zin[5]); T1,T2=M['tunel1'],M['tunel2']
    for s in np.arange(a+20,b,4.2):
        tu=T1[0]-14<s<T1[1]+14 or T2[0]-14<s<T2[1]+14
        for _ in range(3):
            l=-r.uniform(34,106); y0=suelo_en(s,l); pe=abs(suelo_en(s,l-3)-suelo_en(s,l+3))/6
            if pe<.95: pon(f'pino{r.integers(3)}',s,l,r.uniform(0,6),r.uniform(.6,1.05),dy=-.3)
            elif r.random()<.3: pon(r.choice(['roca0','roca1']),s,l,r.uniform(0,6),r.uniform(.8,2.2))
        if not tu and r.random()<.16: pon(r.choice(['roca0','roca1','roca4']),s,-r.uniform(15.6,17.5),0,r.uniform(.5,1.1))
        if r.random()<.35: l=costa[int(s/5)%N]+r.uniform(-3,9); q=W(s,l); q[1]=r.uniform(-.6,.4); pon(r.choice(['roca0','roca4']),s,l,r.uniform(0,6),r.uniform(1.6,4.6),pos=q)
# -------------------------------------------------------- bosque
CAS=[(en('bosque',.18),-50),(en('bosque',.80),-46)]
def bosque():
    a,b=float(F.zin[5]),float(F.zin[6])
    for s in np.arange(a+6,b-6,3.1):
        i=int(s/5)%N; of=OFF[i]; dr=-LIM['der'][i]; iz=LIM['izq'][i]
        for l0,l1,p,den in((max(dr,of+18)+2,108,1.0,4),(iz+1.5,costa[i]-6,.75,1),(of+16,min(dr,60)-2,.13,1)):
            for _ in range(den):
                if r.random()>p or l1<l0: continue
                sg=1 if l0==iz+1.5 else -1; l=sg*r.uniform(l0,l1)
                if any(abs(s-c)<24 and (l>c2-20 if False else -78<l<-14) for c,c2 in CAS): continue
                q=r.random()
                if q<.74: pon(f'pino{r.integers(3)}',s,l,r.uniform(0,6),r.uniform(.8,1.45),dy=-.2,duro=.5 if l0==of+16 else 0,som='pino' if abs(l)<44 else None)
                elif q<.88: pon(f'arbol{r.integers(3)}',s,l,r.uniform(0,6),r.uniform(.9,1.4),duro=.5 if l0==of+16 else 0)
                elif q<.96: pon('helecho',s,l,r.uniform(0,6),r.uniform(1.,1.8))
                else: pon(r.choice(['roca0','roca4']),s,l,r.uniform(0,6),r.uniform(.5,1.4))
        if r.random()<.5: sg=r.choice([-1,1]); pon('helecho',s,sg*r.uniform(of+14.5,of+30),r.uniform(0,6),r.uniform(1.,1.7))
        if of>16: [pon(f'pino{r.integers(3)}',s,r.uniform(-1,1)*(of-15.5),r.uniform(0,6),r.uniform(.7,1.1),dy=-.2) for _ in range(2)]
# -------------------------------------------------------- campos de flores
def flores():
    a,b=float(F.zin[6]),float(F.zin[7])
    for f,l,g in((.16,-74,0),(.34,-86,0),(.52,-72,0),(.70,-84,0),(.27,52,0),(.88,-76,0)):
        s=en('flores',f); q=pon('molino',s,l,math.pi/2*(1 if l<0 else -1)-.35*(1 if l<0 else -1),1.15); yaw=fr(s)[3]+math.pi/2*(1 if l<0 else -1)-.35*(1 if l<0 else -1); d=V(math.sin(yaw),0,math.cos(yaw)); pon('aspas',s,l,0,1.15,pos=q+V(0,10.7*1.15,0)+d*3.35*1.15,az=yaw)
    for f,l in((.24,-92),(.60,-94)): pon('granero',en('flores',f),l,math.pi/2,1.1)
    for s in np.arange(a+20,b-20,21):
        for _ in range(2): l=-r.uniform(62,106); pon(f'arbol{r.integers(3)}',s+r.uniform(-9,9),l,r.uniform(0,6),r.uniform(.8,1.3))
        r.random()<.30 and pon('balas',s,-r.uniform(63,80),r.uniform(0,6),1.)
        r.random()<.6 and pon(f'mata{r.choice([0,1,2])}',s,r.choice([-1,1])*r.uniform(14.5,16.5),0,r.uniform(.8,1.2))
        r.random()<.35 and pon(f'arbol{r.integers(3)}',s,min(LIM['izq'][int(s/5)%N]+3,70),r.uniform(0,6),r.uniform(.7,1.))
    for s in np.arange(a+90,b-60,340): pon('cartel',s,-20,math.pi+.3,1.)
# -------------------------------------------------------- pueblo blanco y puerto
def pueblo():
    a,b=float(F.zin[7]),LAR; pu=M['puerto'][0]-60; pl=(M['plaza'][0]+M['plaza'][1])/2
    pon('iglesia',pl,-34,math.pi/2,1.15)
    for f0,l0 in((0,-21.5),(4,-37),(1,-54),(6,-72),(3,-92)):
        s=a+30+f0
        while s<b-14:
            if abs(s-pl)<24 and l0>-60 or (s>b-62 and l0>-30): s+=9; continue
            t=r.choice(['casa0','casa1','casa2','casa3','casa0','casa3']); l=l0-r.uniform(-.6,1.5)-(9 if s>pu+40 else 0); y=max(suelo_en(s,l+2),suelo_en(s,l-2)); q=W(s,l); q[1]=y-.1; pon(t,s,l,math.pi/2+r.uniform(-.12,.12),r.uniform(.88,1.06),pos=q); s+=r.uniform(11.5,14.5) if l0>-60 else r.uniform(13,22)
            if r.random()<.35: pon('cipres',s-6.6,l0+r.uniform(-3,2),0,r.uniform(.7,1.))
            if r.random()<.45: pon('mata1',s-6.4,l0+4,0,r.uniform(.8,1.3))
    for f0,l0 in((0,22),(7,38),(3,55)):          # las de abajo, hacia el mar: se ven los tejados
        s=a+40+f0
        while s<pu-20:
            if l0<costa[int(s/5)%N]-9 and r.random()<.78: y=max(suelo_en(s,l0+2),suelo_en(s,l0-2)); q=W(s,l0); q[1]=y-.1; pon(r.choice(['casa1','casa3','casa0','casa2']),s,l0,math.pi/2,r.uniform(.8,.98),pos=q)
            r.random()<.3 and pon('cipres',s+7,l0,0,.8); s+=r.uniform(13,19)
    pon('molino2',en('pueblo',.40),-104,math.pi/2,1.2); pon('molino2',en('pueblo',.50),-107,math.pi/2,1.2); pon('molino2',en('pueblo',.30),-106,math.pi/2,1.2)
    for s in np.arange(pu+20,b-30,16): palmera(s,-16.5); palmera(s+8,16.) ; r.random()<.6 and pon('farola',s+4,14,math.pi/2,duro=.3)
    for s in np.arange(pu+30,b-10,13): r.random()<.8 and pon('barca' if r.random()<.7 else 'velero0',s,37+r.uniform(0,3),math.pi/2+r.uniform(-.1,.1),1.15,col(),pos=np.array([W(s,38+r.uniform(0,2))[0],-.12,W(s,38)[2]])); 
    for s in np.arange(pu+36,b-40,29): pon('pergola',s,26,math.pi/2,1.,duro=2.0)
    for s in np.arange(a+22,pu,24): r.random()<.7 and pon('mata1',s,-14.9,0,.8,dy=2.6)
# -------------------------------------------------------- cielo y aves
def cielo():
    for s,l,h in((420,170,95),(980,-190,120),(2300,240,150),(3400,-160,130),(4900,190,120),(6500,-170,150),(9900,230,120),(11300,-150,85),(11600,140,110),(12800,190,100)): q=W(s,l); q[1]=h; pon('globo',s,l,r.uniform(0,6),r.uniform(1.1,1.6),col(),pos=q)
    for s0 in np.arange(40,LAR,260):
        if en('desierto',.1)<s0<en('desierto',.95): continue
        n=r.integers(5,11); l0=r.uniform(24,90); h=r.uniform(14,34); g=r.uniform(0,6.28)
        for _ in range(n): s,l=s0+r.uniform(-24,24),l0+r.uniform(-20,20); q=W(s,l); q[1]=max(q[1]*0+suelo_en(s,l),0)+h+r.uniform(-5,5); pon('gaviota',s,l,0,r.uniform(1.,1.5),pos=q,az=g+r.uniform(-.4,.4))
playa();ciudad();desierto();montana();bosque();flores();pueblo();cielo(); mar(0,LAR,120); mar(0,float(F.zin[3]),60,24)
# -------------------------------------------------------- a disco
S.MAL.clear(); nombres=list(PZ); idn={n:i for i,n in enumerate(nombres)}; info={}
for n in nombres:
    p,ve=PZ[n]; info[n]=[idn[n],ve]
    for mt,v,nn,u,w,c,i in p.malla(): S.mete('pieza',idn[n],mt,v,nn,u,w,c,i)
S.guarda('piezas'); json.dump(info,open('/tmp/costa/piezas_info.json','w'))
buf=[];tab=[];pos=0; cuenta={}
for (k,n),L in sorted(SI.items(),key=lambda q:(q[0][0],q[0][1])):
    A=np.array(L,float); m=len(A); ce=np.array([A[:,0].mean(),0,A[:,2].mean()]).round(); c,s_=np.cos(A[:,3])*A[:,4],np.sin(A[:,3])*A[:,4]; o=np.zeros((m,20),np.float32)
    o[:,0]=c;o[:,2]=s_;o[:,3]=A[:,0]-ce[0]; o[:,5]=A[:,4]*A[:,5];o[:,7]=A[:,1]; o[:,8]=-s_;o[:,10]=c;o[:,11]=A[:,2]-ce[2]; o[:,12:16]=1; tin=A[:,6:9]; o[:,16:19]=np.where(tin<=.04045,tin/12.92,((tin+.055)/1.055)**2.4); o[:,19]=A[:,9]
    cuenta[n]=cuenta.get(n,0)+m
    # caja que lo contiene
    p,ve=PZ[n]; al=max(v[:,1].max() for v in p.v)*A[:,4].max()*A[:,5].max(); ra=max(np.hypot(v[:,0],v[:,2]).max() for v in p.v)*A[:,4].max(); ab=[o[:,3].min()-ra,A[:,1].min()-6-(12 if n=='globo' else 0)*2,o[:,11].min()-ra,np.ptp(o[:,3])+2*ra,np.ptp(A[:,1])+al+12+(24 if n=='globo' else 0),np.ptp(o[:,11])+2*ra]
    lod=n+'_l' if n+'_l' in idn else ''
    tab.append([idn[n],idn[lod] if lod else -1,m,pos,ve,PZ[lod][1] if lod else 0,ce[0],ce[2],*[round(float(q),2) for q in ab]]); buf.append(o.tobytes()); pos+=m*20
print('sitios',len(tab),pos//20,'piezas',{k:v for k,v in cuenta.items()})
json.dump(tab,open('/tmp/costa/sitios.json','w')); open('/tmp/costa/sitios.bin','wb').write(b''.join(buf)); np.save('/tmp/costa/duro.npy',np.array(DURO,np.float32)); print('duros',len(DURO),'sombras',len(SOM))
# -------------------------------------------------------- sombras: siluetas proyectadas con el sol de la mañana
from PIL import Image,ImageDraw,ImageFilter
EL=math.radians(44); AZ=0.9; DX,DZ=-math.sin(AZ)/math.tan(EL),-math.cos(AZ)/math.tan(EL); dirv=np.array([-math.sin(AZ),-math.cos(AZ)]); per=np.array([dirv[1],-dirv[0]]); tipos=['palma0','palma1','palma2','sombrilla','arbol','cactus','pino']; mod=dict(arbol='arbol0',cactus='cactus0',pino='pino0'); at=Image.new('L',(1024,512),0); caj={}
for k,t in enumerate(tipos):
    p=PZ[mod.get(t,t)][0]; v=np.vstack(p.v); q=np.stack([v[:,0]+v[:,1]*DX,v[:,2]+v[:,1]*DZ],1); a=q@dirv; b=q@per; a0,a1,b0,b1=a.min()-.2,a.max()+.2,b.min()-.2,b.max()+.2; im=Image.new('L',(512,512),0); d=ImageDraw.Draw(im); X=(b-b0)/(b1-b0)*500+6; Y=(a-a0)/(a1-a0)*500+6
    for i in range(0,len(v),3): d.polygon([(X[i+j],Y[i+j]) for j in range(3)],fill=255)
    im=im.filter(ImageFilter.GaussianBlur(2.2)).resize((256,256),Image.LANCZOS); at.paste(im,((k%4)*256,(k//4)*256)); caj[t]=(a0,a1,b0,b1,k)
at.save('/home/claude/cardakar/texturas/i_sombras.png')
S.MAL.clear(); G={}
for t,x,y,z,yaw,e,k in SOM: G.setdefault(k,[]).append((t,x,y,z,e))
import perfil as Pf
from scipy.spatial import cKDTree
arb=cKDTree(PT); ns=5
for k,L in G.items():
    v=[];u=[];ix=[]
    P=[]
    for t,x,y,z,e in L:
        a0,a1,b0,b1,c=caj[t]; b_=len(P)
        for i in range(ns):
            for j in range(2): a=(a0+(a1-a0)*i/(ns-1))*e; b=(b0+(b1-b0)*j)*e; g=np.array([x,z])+dirv*a+per*b; P.append((g[0],g[1])); u.append([((c%4)+.012+.976*j)/4,((c//4)+.012+.976*i/(ns-1))/2])
        for i in range(ns-1): A=b_+i*2; ix+=[A,A+1,A+2,A+1,A+3,A+2]
    P=np.array(P); dd,jj=arb.query(P); rel=P-PT[jj]; la=(rel*IZ[jj]).sum(1); ti=jj+(rel*Pf.TG[jj]).sum(1)/5; i0=np.floor(ti).astype(int); f=ti-i0; h=np.array([ (np.interp(l,O.LC,O.H[a%N])*(1-q)+np.interp(l,O.LC,O.H[(a+1)%N])*q) for l,a,q in zip(np.clip(la,-109,109),i0,f)])
    v=np.stack([P[:,0],np.maximum(h,.02)+.07,P[:,1]],1); ix=np.array(ix).reshape(-1,3); fn=np.cross(v[ix[:,1]]-v[ix[:,0]],v[ix[:,2]]-v[ix[:,0]]); ix[fn[:,1]>0]=ix[fn[:,1]>0][:,[0,2,1]]; o=np.r_[v.mean(0)[0],0,v.mean(0)[2]].round(); S.mete('sombra',k,f'sombra|{o[0]:.0f}|{o[2]:.0f}|330',v-o,np.tile([[0,1.,0]],(len(v),1)),u,np.zeros((len(v),2)),np.ones((len(v),4)),ix.ravel())
S.guarda('sombras')
