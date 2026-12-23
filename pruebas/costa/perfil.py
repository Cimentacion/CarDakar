#!/usr/bin/env python3
"""Perfil lateral de la carretera por zonas, relieve de toda la isla y distancia a la orilla → /tmp/costa/perfil.npz"""
import numpy as np
from scipy.ndimage import gaussian_filter1d as gf, gaussian_filter as gf2, distance_transform_edt as edt, map_coordinates
from scipy.spatial import cKDTree
B=np.load('/tmp/costa/base.npz',allow_pickle=True); PT,TG,IZ,CU,YR,OFF,ZW,zi,s,LAR=[B[k] for k in('PT','TG','IZ','CU','YR','OFF','ZW','zi','s','LAR')]; LAR=float(LAR); N=len(s); M={q[0]:(float(q[1]),float(q[2])) for q in B['marcas']}; zin=B['zin']
PASO=5.0
LC=np.array([-110,-96,-84,-74,-66,-59,-53,-48]+list(range(-44,45,2))+[48,53,59,66,74,84,96,110],float); NC=len(LC)
R=12.0
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
rr=lambda a,b,x:np.clip((x-a)/(b-a),0,1)
# ------------------------------------------------ ruido
def ruido(x,z,esc,sem):
    r=np.random.default_rng(sem); g=r.random((256,256)); u=x/esc;v=z/esc; i=np.floor(u).astype(int);j=np.floor(v).astype(int); f=u-i;h=v-j; f=f*f*(3-2*f);h=h*h*(3-2*h); G=lambda a,b:g[(i+a)%256,(j+b)%256]
    return (G(0,0)*(1-f)+G(1,0)*f)*(1-h)+(G(0,1)*(1-f)+G(1,1)*f)*h
def fbm(x,z,esc,sem,o=4): 
    t=0;a=.5;q=0
    for k in range(o): t=t+a*ruido(x,z,esc/2**k,sem+k*7);q+=a;a*=.5
    return t/q
def cresta(x,z,esc,sem,o=4):
    t=0;a=.5;q=0
    for k in range(o): t=t+a*(1-np.abs(2*ruido(x,z,esc/2**k,sem+k*7)-1))**1.6;q+=a;a*=.5
    return t/q
en=lambda k,a=25: ss(M[k][0]-a,M[k][0],s)*(1-ss(M[k][1],M[k][1]+a,s))
TUN1=((s>=M['tunel1'][0])&(s<=M['tunel1'][1])).astype(float); TUN2=((s>=M['tunel2'][0])&(s<=M['tunel2'][1])).astype(float); PUERTO=np.maximum(ss(M['puerto'][0]-90,M['puerto'][0]-10,s),(s<60)*(1-ss(0,60,s)))
# orilla que se quiere en cada zona (metros a la izquierda)
SH=np.zeros(N); o=[62+9*np.sin(s/95)+5*np.sin(s/37),50+4*np.sin(s/80),0*s,47+6*np.sin(s/70)+4*np.sin(s/31),40+7*np.sin(s/55)+4*np.sin(s/23),84+12*np.sin(s/90)+7*np.sin(s/33),80+8*np.sin(s/75)+3*np.sin(s/29),66+6*np.sin(s/60)]
for k in range(8): SH+=ZW[:,k]*o[k]
SH=np.where(PUERTO>0,SH*(1-PUERTO)+PUERTO*40,SH)
def perfil(i,L):
    """alto en (muestra i, lateral L) — i y L del mismo tamaño"""
    y=YR[i]; of=OFF[i]; q=PT[i]+IZ[i]*L[...,None]; x,z=q[...,0],q[...,1]; S=s[i]; al=np.abs(L); a=al-of-R; iz=L>0; sh=SH[i]; w=ZW[i]
    n1=fbm(x,z,46,11)-.5; n2=fbm(x,z,19,31,3)-.5; n3=ruido(x,z,7,51)-.5; n0=fbm(x,z,130,71)-.5; cr=cresta(x,z,60,91,3)
    d=np.maximum(sh-of-R,8)            # del arcén a la orilla
    H=np.zeros(L.shape+(8,))
    # playa
    ar=(y-.7)*(1-rr(9,d,a))**1.15+(n1*.9+n3*.25)*ss(10,20,a)*(1-ss(d-14,d-4,a)); ar=np.where(a>d,-(a-d)*.085,ar); H[...,0]=np.where(iz,np.where(a<8,y,np.where(a<10,y+(ar-y)*rr(8,10,a),ar)), y+ss(9,46,a)*(1.2+n1*4)+ss(34,100,a)*(5+16*(n0+.35)))
    # ciudad
    ar=(y-1.5)*(1-rr(11,d,a))**1.1+(n1*.6+n3*.2)*ss(12,20,a)*(1-ss(d-12,d-4,a)); ar=np.where(a>d,-(a-d)*.09,ar); H[...,1]=np.where(iz,np.where(a<10,y,np.where(a<11,y+(ar-y)*rr(10,11,a),ar)),y+.0*a+ss(60,110,a)*(3+8*(n0+.3)))
    # puente (el tablero va aparte): fondo del mar
    H[...,2]=np.where(a<1.9,y,-7+n1*3)
    # desierto: llano rojizo, borde de rocas y cortado; por la derecha, escalones de roca
    dn=(np.sin(x*.043+n1*7)*.5+.5)**1.5*2.1+n2*.8; c=d-6; b=np.where(iz,y+ss(3,14,a)*dn*(1-ss(c-9,c-3,a))+(1.2+1.5*(n2+.5)+1.5*(cr-.4))*ss(c-7,c-2.5,a)*(1-ss(c,c+1.5,a)),0); b=np.where(iz&(a>c),b+(-4-b)*ss(c,c+7.5+n2*4,a)**.8,b)
    e=(cr*.6+n0+.55); der=y+ss(3,16,a)*dn*(1-ss(38,50,a)); f=a+n2*14+n1*16; der=der+(3.5*ss(41,44,f)+5.5*ss(49,53,f)+7*ss(64,69,f)+8*ss(82,88,f))*np.clip(e*1.35,0,1.4)+n3*.7*ss(40,46,a); H[...,3]=np.where(iz,b,der)
    # montaña: cornisa
    cae=rr(1.9,np.maximum(d,12),a); f=y*(1-cae**(.62+.18*n1))+(n2*7+n3*2.5)*ss(2.5,8,a)*(1-ss(d-6,d,a)); f=np.where(a>d,-(a-d)*.35-1,f); t1=TUN1[i]
    lom=y+9.5*rr(2.1,4,a)+3*ss(4,9,a); f1=np.where(a<9,lom,(y+12.5)*(1-rr(9,np.maximum(d,18)+3,a)**.7)+(n2*7)*ss(9,14,a)*(1-ss(d-6,d,a))); f1=np.where(a>d+3,-(a-d)*.35-1,f1); f=f*(1-t1)+f1*t1
    am=a-2.3*np.maximum(TUN1,TUN2)[i]          # en los túneles la roca empieza detrás de la pared
    mu=np.where(am>1.7,(15+5*n1)*rr(1.7,7+2.5*n2,am)**.75+ss(6,34,am)*(17+22*n1)+ss(28,100,am)*(26+50*(n0+.25))+(n2*5+n3*2)*ss(2.5,7,am),0); H[...,4]=np.where(iz,np.where(a<1.9,y,f),y+mu)
    # bosque
    baja=(y+.2)*(1-ss(4,d,a)**.85)+(n1*5+n2*1.6)*ss(6,20,a)*(1-ss(d-16,d-4,a)); baja=np.where(a>d,-(a-d)*.12,baja); H[...,5]=np.where(iz,np.where(a<4,y,baja),y-.45*ss(1.5,3,a)*(1-ss(4,7,a))+ss(4,46,a)*(8+13*n1)+ss(36,100,a)*(9+30*(n0+.3))+n2*1.5*ss(4,10,a))
    # flores: campos llanos, talud y mar
    c=d-9; b=np.where(a<c,y+(n1*.7)*ss(8,20,a),0); b=np.where(a>=c,y+n1*.7+(-3-y-n1*.7)*ss(c,c+10+n2*4,a),b); H[...,6]=np.where(iz,b,y+n1*.8*ss(8,20,a)+ss(50,100,a)*(3+12*(n0+.25)))
    # pueblo: bancales a los dos lados; en el puerto, muelle
    esc=lambda a,h: h*(rr(1.8,3,a)+rr(15,16.2,a)+rr(30,31.2,a)+rr(46,48,a)+rr(64,66,a)+.8*rr(84,87,a)); P=PUERTO[i]
    b=y-esc(a,np.maximum((y+2)/4.2,.3)); b=np.where(a>d-8,b+(-3-b)*ss(d-8,d+2,a),b); m=np.where(a<21,y,np.where(a<22.5,y+(-5-y)*rr(21,22.5,a),-5)); b=b*(1-P)+m*P; H[...,7]=np.where(iz,b,y+esc(np.maximum(a-9*P,0),3.1)+n1*.5*ss(20,30,a))
    h=(H*w).sum(-1)
    # horquillas: dos calzadas a distinta altura con un cerro en medio
    if of.max()>0:
        k=ss(4,26,of); dy=np.where(iz,-3.2,3.2)*k; h=h+dy*(1-ss(0,40,a)); e=of-R-al; des=w[...,3]>w[...,5]; cer=np.where(des,13.5*ss(1.2,4.2,e+n2*2)+2.5*ss(5,8,e)+n3*1.2*ss(2,4,e),6.5*ss(1.5,11,e)+n2*1.5*ss(2,5,e)); rel=(cer+y+dy*(1-ss(0,9,e)))
        h=np.where(e>1.0,rel,np.where(a<1.0,y+dy*np.where((of<14),np.clip(al/6,0,1),1),h))
    plano=a<1.95
    return np.where(plano&(of<=.01),y,h)
if __name__=='__main__':
    I,L=np.meshgrid(np.arange(N),LC,indexing='ij'); H=perfil(I,L)
    # orilla de verdad: primer cruce con el mar hacia fuera
    ori=np.full(N,np.nan)
    for i in range(N):
        k=np.where((H[i]<=0)&(LC>13))[0]
        if len(k): k=k[0]; a,b=H[i,k-1],H[i,k]; ori[i]=LC[k-1]+(LC[k]-LC[k-1])*(a/(a-b) if a>0 else 0)
    pu=ZW[:,2]; u=np.clip((s-M['puente'][0]+30)/(M['puente'][1]-M['puente'][0]+60),0,1); bahia=-(26+360*np.sin(np.pi*u)**.8)
    enp=(s>M['puente'][0]-10)&(s<M['puente'][1]+10); costa=np.where(enp,bahia,np.nan_to_num(ori,nan=110.)); cs=costa.copy(); print('orilla',np.nanmin(ori[~enp]),np.nanmax(ori[~enp]))
    # ---------------------------------------------- isla entera
    PG=10.0; mn=PT.min(0)-640; mx=PT.max(0)+640; nx,nz=((mx-mn)/PG).astype(int)+1; X=mn[0]+np.arange(nx)*PG; Zg=mn[1]+np.arange(nz)*PG; GX,GZ=np.meshgrid(X,Zg,indexing='xy'); Q=np.stack([GX.ravel(),GZ.ravel()],1)
    from PIL import Image,ImageDraw
    esc=2; im=Image.new('L',(nx*esc,nz*esc),0); pol=PT+IZ*costa[:,None]; ImageDraw.Draw(im).polygon([tuple((p-mn)/PG*esc) for p in pol],fill=255); T=np.asarray(im)>0
    # islotes
    r=np.random.default_rng(8); isl=[]
    for k in range(16):
        i=r.integers(N) if k>3 else int((M['puente'][0]+[180,420,700,900][k])/5); l=(r.uniform(150,420) if k>3 else [120,-150,140,170][k]); p=PT[i]+IZ[i]*(costa[i]*(k>3)+l); isl.append([p[0],p[1],r.uniform(14,46),r.uniform(5,22)])
    yy,xx=np.mgrid[0:nz*esc,0:nx*esc]; wx=mn[0]+xx*PG/esc; wz=mn[1]+yy*PG/esc
    HI=np.zeros(T.shape)
    for x,z,ra,al in isl:
        m=(np.abs(wx-x)<ra*2)&(np.abs(wz-z)<ra*2); d=np.hypot(wx[m]-x,wz[m]-z)/ra+(fbm(wx[m],wz[m],22,3,3)-.5)*.9; T[m]|=d<1; HI[m]=np.maximum(HI[m],al*np.clip(1-d**2,0,1)**.6)
    dm=edt(~T)*PG/esc; dt=edt(T)*PG/esc; SD=dm-dt           # + = mar adentro
    np.save('/tmp/costa/sd.npy',SD)
    # relieve tierra adentro
    arb=cKDTree(PT); D,J=arb.query(Q); rel=Q-PT[J]; lat=(rel*IZ[J]).sum(1); zn=np.stack([gf(ZW[:,k],40,mode='wrap') for k in range(8)],1)[J]
    # vecinos suaves: media de pesos por varios puntos
    A=(zn*np.array([26,16,30,46,190,78,20,58])).sum(1); yv=gf(YR,30,mode='wrap')[J]; x,z=Q.T; dti=map_coordinates(dt,[(z-mn[1])/PG*esc,(x-mn[0])/PG*esc],order=1,mode='nearest')
    A=gf2(A.reshape(nz,nx),9).ravel(); yv=gf2(yv.reshape(nz,nx),6).ravel(); mon=gf2(zn[:,4].reshape(nz,nx),10).ravel()
    dd=np.maximum(-lat,0); H0=yv*np.exp(-dd/420)+4; ond=fbm(x,z,420,5,5); cre=cresta(x,z,520,15,5)
    HF=H0+ss(70,560,D)*A*(.25+1.1*(ond-.25)*(1-mon)+mon*1.3*cre)
    C=PT.mean(0); pm=PT[int((M['tunel1'][1]+300)/5)]; V=C+(pm-C)*.30; rv=np.hypot(x-V[0],z-V[1]); an=np.arctan2(z-V[1],x-V[0]); rv2=rv*(1+.10*np.sin(an*3+1)+.06*np.sin(an*7))
    vol=560*np.exp(-(rv2/520)**1.25); bar=(cresta(np.cos(an)*900+3000,np.sin(an)*900+3000+rv*.2,170,25,3)-.45)*150*np.exp(-((rv-560)/380)**2); cra=np.where(rv<95,vol.max()*0+0,0); vol=np.minimum(vol+bar,440+26*np.cos(an*2)+18*np.sin(an*5))-ss(110,30,rv)*70
    HF=HF+np.maximum(vol,0)
    HF=np.where(dti>0,np.minimum(HF,1.0+dti*.42+np.maximum(dti-60,0)*3),-6.0-np.minimum(0,0))
    hi=map_coordinates(HI,[(z-mn[1])/PG*esc,(x-mn[0])/PG*esc],order=1); HF=np.where(hi>0,np.maximum(HF*(D>300)*0+hi-1.,hi-1.),HF)
    HF=HF.reshape(nz,nx)
    # la franja de la carretera se funde con la isla por la derecha
    fr=(np.abs(lat)<125)&(D<128); ix=np.clip(np.round(J+(rel*TG[J]).sum(1)/5).astype(int),0,N-1); hp=np.full(len(Q),np.nan); hp[fr]=perfil(ix[fr],np.clip(lat[fr],-110,110)); kmez=np.where(enp[ix],1.0,ss(-58,-108,lat)); kmez=np.where(lat>0,np.where(enp[ix],1.,0),kmez)
    G=HF.ravel().copy(); G[fr]=hp[fr]*(1-kmez[fr])+G[fr]*kmez[fr]; G=G.reshape(nz,nx); 
    # tabla: borde derecho = isla
    WX=PT[I]+IZ[I]*L[...,None]; hf=map_coordinates(HF,[(WX[...,1]-mn[1])/PG,(WX[...,0]-mn[0])/PG],order=1); km=ss(-58,-108,L); H=H*(1-km)+hf*km
    bp=np.minimum(ss(M['puente'][0]-20,M['puente'][0]+60,s),1-ss(M['puente'][1]-60,M['puente'][1]+20,s))[:,None]; H=np.where(np.abs(L)>13.95,H*(1-bp)+np.minimum(hf,H)*bp,H)
    H=np.where((L>0),H,H); print('H',H.min(),H.max(),'isla',G.max(),G.shape)
    np.savez('/tmp/costa/perfil.npz',H=H.astype(np.float32),LC=LC,G=G.astype(np.float32),HF=HF.astype(np.float32),mn=mn,PG=PG,costa=costa,isl=np.array(isl),V=V,enp=enp,SH=SH,PUERTO=PUERTO,TUN1=TUN1,TUN2=TUN2)
    # dibujo
    sm=lambda a:np.clip(a,0,255).astype(np.uint8)
    gy,gx=np.gradient(G,PG); luz=np.clip(.75-gx*.5+gy*.35,.3,1.35); t=np.clip(G/420,0,1)[...,None]; col=np.where(G[...,None]>.2,np.array([120,170,80])*(1-t)+np.array([235,235,240])*t,np.array([30,120,170])); col=col*np.where(G>.2,luz,1)[...,None]; im=Image.fromarray(sm(col)); d=ImageDraw.Draw(im); d.line([tuple((p-mn)/PG) for p in PT],fill=(50,50,60),width=2); im.transpose(Image.ROTATE_180).resize((nx*2,nz*2)).save('/tmp/costa/isla.png')
