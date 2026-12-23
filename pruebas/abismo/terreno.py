#!/usr/bin/env python3
"""El terreno de fuera: playa con el mar a la izquierda, ladera del bosque gigante, valle de la presa (a la izquierda) con su embalse (a la
derecha) y la montaña que tapa las piscinas. alto(x,z) = mundo entero; perfil(s,l) = la franja de ±110 m junto a la carretera."""
from malla import *
from scipy.spatial import cKDTree
from scipy.interpolate import PchipInterpolator
sF=4340.; NF=int(sF/5)+1; arb=cKDTree(PT); arf=cKDTree(PT[:NF]); LAGO=116.0
P1,P2=M['presa']; SC=(P1+P2)/2; pc,tc,ic,_=[np.asarray(q) for q in fr(SC)]; EJE=ic; PER=tc          # el valle sale de la presa hacia la izquierda
CO=PchipInterpolator([-3000,-700,0,400,620,800,1000,1300,1900,2600,3400,4400,6000],[-60,40,64,72,112,176,226,400,1100,2050,3100,3700,3900])          # x de la orilla según z
def tierra(x,z): e=2.; m=(CO(z+e)-CO(z-e))/(2*e); return (CO(z)-x)/np.sqrt(1+m*m)          # metros tierra adentro (negativo = mar)
def sl(x,z):
    q=np.stack([np.ravel(x),np.ravel(z)],1); d,j=arb.query(q); r=q-PT[j]; l=(r*IZ[j]).sum(1); s=j*PASO+(r*TG[j]).sum(1)/np.maximum(.35,1-l*CU[j]); return d.reshape(np.shape(x)),np.clip(s,0,LAR-.01).reshape(np.shape(x)),l.reshape(np.shape(x))
_K=np.arange(0,N,8)
def suave(x,z,d,s,campos):
    """lo que depende de la carretera, lejos de ella, es una media de toda la carretera (si no, se ven costuras)"""
    q=np.stack([np.ravel(x),np.ravel(z)],1); r=[np.zeros(len(q)) for _ in campos]
    for a in range(0,len(q),20000):
        w=1/(((q[a:a+20000,None]-PT[_K][None])**2).sum(-1)+300.)**2.2; w/=w.sum(1)[:,None]
        for k,c in enumerate(campos): r[k][a:a+20000]=w@c[_K]
    f=ss(90,260,d); i=np.clip(s/PASO,0,N-1); return [np.interp(i,np.arange(N),c)*(1-f)+q_.reshape(np.shape(x))*f for c,q_ in zip(campos,r)]
_pl=ss(1250,850,SS);_su=ss(5030,5110,SS);_fb=ss(4330,4400,SS)
def alto(x,z):
    x=np.asarray(x,float);z=np.asarray(z,float); d,s,l=sl(x,z); yr,pl,su,fb=suave(x,z,d,s,(YR,_pl,_su,_fb)); tr_=tierra(x,z); u=(x-pc[0])*EJE[0]+(z-pc[1])*EJE[1]; v=(x-pc[0])*PER[0]+(z-pc[1])*PER[1]
    n1=cresta(x,z,760,3); n2=fbm(x,z,240,9); n3=fbm(x,z,60,21,3)-.5
    # tierra firme cerca de la carretera y montes al alejarse
    y=yr+(d-30).clip(0)*.05+n3*7*ss(30,120,d)+n2*46*ss(60,300,d)+n1*250*ss(180,900,d)
              # detrás de la playa: dunas, y al fondo un monte
    y=y*(1-pl)+pl*(yr+n3*3*ss(26,60,d)+ss(60,240,d)*(26+n2*60)+n1*210*ss(180,700,d))
    y=y*(1-su)+su*(236+n2*50+n1*230*ss(60,600,d)+n3*8)          # encima de las piscinas, montaña
    fb=fb*(1-su); y=y*(1-fb)+fb*(119+ss(62,240,d)*(40+n2*50+n1*150))
    # hacia el mar todo baja
    y=np.minimum(y,1.5+np.maximum(tr_,0)*(.10+.35*ss(30,260,tr_))+np.where(s>1100,30*ss(20,120,tr_),0)); y=np.where((l>0)&(s<1150)&(d<115),y*0+np.where(True,(yr*ss(4,46,tr_)),0),y)
    # el valle: se abre hacia el mar
    v=v+95*np.sin(u/330.)*ss(90,520,u)*ss(-1,1,u); hv=3+118*(np.abs(v)/(436+.12*np.maximum(u,0)))**2.0+(n2*30+n1*42)*ss(90,460,np.abs(v))-7; dentro=((s>3120)&(s<4100)&(l>0))|((u>40)&~((s>3120)&(s<4100))); y=np.where(dentro,np.minimum(y,np.where(u>-60,hv,1e9)),y)
    # el embalse, al otro lado
    he=92+44*(np.abs(v)/(430+.05*np.abs(u)))**2.2+460*ss(-850,-1750,u)+n2*10; lago=((s>3120)&(s<4100)&(l<0))|((u<-40)&~((s>3120)&(s<4100))); y=np.where(lago&(u>-1700),np.minimum(y,he),y)
    y=np.where(tr_<0,np.maximum(tr_*.16,-14),y); return y
def cerca(s,l):
    """perfil junto a la carretera, relativo a la rasante"""
    s=np.asarray(s,float);l=np.asarray(l,float); a=np.abs(l); p=W(s,l); x,z=p[...,0],p[...,2]; n=fbm(x,z,26,31,3)-.5; m=fbm(x,z,8,41,2)-.5
    bo=ss(980,1130,s)*(1-ss(3000,3110,s)); h=np.zeros(a.shape)
    b=-.12*ss(12.4,14,a)+(n*1.3+m*.35)*ss(14,20,a)+(2.6+n*3)*ss(27.5,34,a)+(n*4)*ss(36,60,a); h=h+bo*b          # bosque: cuneta, claro y talud
    pl=1-ss(980,1130,s); d=(-.05*ss(12.4,13.4,a)+(n*1.6+.7)*ss(17,26,a)+2.0*ss(25,31,a)+(n*7+1.5)*ss(30,60,a)); h=h+pl*np.where(l<0,d,0)          # playa, lado de tierra
    ex=ss(3000,3060,s); return h+ex*(-.03)*ss(12.4,13,a)
def perfil(s,l):
    """altura absoluta de la franja"""
    s=np.asarray(s,float);l=np.asarray(l,float); a=np.abs(l); p=W(s,l); x,z=p[...,0],p[...,2]; yr=p[...,1]; T=alto(x,z); c=yr+cerca(s,l)
    pl=1-ss(980,1130,s); tr_=tierra(x,z); are=yr*ss(3,40,tr_)**.9+(fbm(x,z,18,51,2)-.5)*.7*ss(2,14,tr_)*ss(22,30,a)+np.where(tr_<3,(tr_-3)*.09,0); w=ss(21.5,34,a); mar=c*(1-w)+np.minimum(are,yr)*w
    k=ss(36,104,a); y=c*(1-k)+T*k; y=np.where((l>0)&(pl>0),y*(1-pl)+mar*pl,y); fl=ss(3030,3120,s); k2=ss(16,70,a); return y*(1-fl)+fl*(yr*(1-k2)+np.minimum(T,yr+3)*k2)
if __name__=='__main__':
    from PIL import Image
    X,Z=np.meshgrid(np.arange(-2600,4200,20.),np.arange(-1500,8000,20.)); Y=alto(X,Z); gz,gx=np.gradient(Y,20); L=np.clip((gx*-.6+gz*-.5+.7)/np.sqrt(1+gx**2+gz**2),0,1); im=np.stack([L*200,L*(120+Y*.3).clip(0,255),L*140],-1); im[Y<0]=(20,60,140); im=im[::-1,::-1]; I=Image.fromarray(im.clip(0,255).astype(np.uint8).copy()); 
    for i in range(0,N,4): a=int((4200-PT[i][0])/20);b=int((8000-PT[i][1])/20); I.putpixel((min(max(a,0),I.width-1),min(max(b,0),I.height-1)),(255,40,40))
    I.resize((I.width*2,I.height*2)).save('/tmp/abismo/terr.png'); print(Y.min(),Y.max(),I.size)
