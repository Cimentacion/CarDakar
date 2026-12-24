"""Pluma de avestruz: color + transparencia. Izquierda: esmeralda; derecha: blanca. Deja texturas/pluma.png (512×512, dos de 256)"""
import numpy as np, cv2, math, os
S=3; H=512; W=256; rng=np.random.default_rng(4); out=np.zeros((H,W*2,4),np.uint8)
for q,(a,b,c) in enumerate((((8,96,66),(44,190,132),(168,240,206)),((206,200,196),(250,246,240),(255,255,255)))):
    im=np.zeros((H*S,W*S,3),np.uint8); im[:]=a; al=np.zeros((H*S,W*S),np.uint8); cx=W*S/2; n=900
    for k in range(n):
        t=(k/n)**.92; y=H*S*(.965-.86*t); l=1 if k%2 else -1; an=W*S*.46*(math.sin(math.pi*min(1,.14+t*.98))**.55)*(.72+.34*rng.random())*(1-.30*t**3); ca=.10+.34*rng.random(); pts=[]
        for u in np.linspace(0,1,14): pts.append((cx+l*an*(u**.86)*(1-.10*u*u), y-H*S*.115*u*(1-.35*t)+H*S*ca*.42*u**2.6+3*S*math.sin(u*9+k)))
        f=rng.random(); col=np.array(a)*(1-f)+np.array(b)*f; col=col if rng.random()>.16 else np.array(c); p=np.array(pts,np.float32); 
        for i in range(13): g=max(1,int(round(S*(1.7-1.2*i/13)))); cv2.line(im,tuple(int(v) for v in p[i]),tuple(int(v) for v in p[i+1]),tuple(int(v) for v in col*(.72+.30*i/13)),g+1,cv2.LINE_AA); cv2.line(al,tuple(int(v) for v in p[i]),tuple(int(v) for v in p[i+1]),255,g,cv2.LINE_AA)
    cv2.line(im,(int(cx),int(H*S*.155)),(int(cx),H*S),tuple(int(v) for v in np.array(b)*.5+np.array(c)*.4),3*S,cv2.LINE_AA); cv2.line(al,(int(cx),int(H*S*.155)),(int(cx),H*S),255,3*S,cv2.LINE_AA)
    # el color rebasa por fuera para que el borde no salga oscuro
    m=cv2.dilate((al>40).astype(np.uint8),np.ones((9,9),np.uint8)); im2=cv2.blur(im,(9,9)); im=np.where((al>40)[...,None],im,im2); im=cv2.resize(im,(W,H),interpolation=cv2.INTER_AREA); al=cv2.resize(al,(W,H),interpolation=cv2.INTER_AREA); al=np.clip(al.astype(int)*1.25,0,255).astype(np.uint8); out[:,q*W:(q+1)*W,:3]=im[...,::-1]; out[:,q*W:(q+1)*W,3]=al
r=os.path.dirname(os.path.abspath(__file__))+'/../../texturas/pluma.png'; cv2.imwrite(r,out); bg=np.full((H,W*2,3),(90,60,40),np.uint8); A=out[...,3:]/255.; cv2.imwrite('/tmp/pl.png',(bg*(1-A)+out[...,:3]*A).astype(np.uint8))
