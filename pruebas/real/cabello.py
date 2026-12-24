"""Mechones de pelo: gris + transparencia, cuatro distintos en fila. La raíz abajo (v = 1), las puntas arriba. Deja texturas/cabello.png (512×512)"""
import numpy as np, cv2, math, os
S=3; H=512; W=128; R=np.random.default_rng(8); out=np.zeros((H,W*4,4),np.uint8)
for q in range(4):
    im=np.full((H*S,W*S),120,np.uint8); al=np.zeros((H*S,W*S),np.uint8); L=[]
    for k in range(150):
        x0=R.normal(0,.20); x0=max(-.43,min(.43,x0)); larg=1-abs(x0)*.75*R.random()-.34*R.random()**2; tip=(x0*(.10+.35*R.random())+R.normal(0,.05)+.10*math.sin(q*2.1)); L.append((R.random(),x0,larg,tip,R.random()*6.28,R.normal(0,.020)))
    for z,x0,larg,tip,fa,am in sorted(L):
        t=np.linspace(0,1,40); x=x0+(tip-x0)*t**1.7+am*np.sin(t*5+fa)*t; P=np.stack([(x+.5)*W*S,(1-t*larg*.985)*H*S],1); g=int(70+150*z+R.normal(0,14)); g=max(40,min(250,g)); an=5.2*S*(.55+.6*R.random())
        for i in range(39): w=max(1,int(an*(1-t[i])**.62*.62+.5)); a,b=[tuple(int(v) for v in P[j]) for j in(i,i+1)]; cv2.line(im,a,b,g,w+2,cv2.LINE_AA); cv2.line(al,a,b,255,w,cv2.LINE_AA)
    m=(al>40).astype(np.uint8); b=cv2.blur((im*m).astype(np.float32),(61,61))/np.maximum(cv2.blur(m.astype(np.float32),(61,61)),1e-3); im=np.where(m>0,im,np.clip(b,0,255)).astype(np.uint8)
    im=cv2.resize(im,(W,H),interpolation=cv2.INTER_AREA); al=cv2.resize(al,(W,H),interpolation=cv2.INTER_AREA); al[:,:2]=0; al[:,-2:]=0; out[:,q*W:(q+1)*W,:3]=im[...,None]; out[:,q*W:(q+1)*W,3]=al
r=os.path.dirname(os.path.abspath(__file__))+'/../../texturas/cabello.png'; cv2.imwrite(r,out); A=out[...,3:]/255.; cv2.imwrite('/tmp/cab.png',(np.array([90,60,40])*(1-A)+out[...,:3]*A).astype(np.uint8))
