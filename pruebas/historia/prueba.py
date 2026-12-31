import sys; from mundo import *
cs=caminos(); ks=[int(q) for q in sys.argv[1].split(",")]
import cv2
for k in ks:
    e=crudo(k,cs); e.SOM=sombra(e.H,G16,e.luz["sol"],0.05,4000.0); e.som=np.minimum(sombra(e.h,G4,e.luz["sol"],0.045,420.0),np.clip(e.N.de(e.SOM,e.M),0,1)*1.15).clip(0,1); e.AO=np.ones_like(e.H); e.ao=np.ones_like(e.h)
    im=np.clip(tono(e.rgb*(np.array(e.luz["luz"])*e.som[...,None]*0.45+np.array(e.luz["cielo"])*0.6)),0,1)[::-3,::-3]
    im=(im*255).astype(np.uint8)[...,::-1].copy(); cv2.putText(im,"%d %s h %.0f..%.0f"%(k,ORDEN[k],e.h.min(),e.h.max()),(8,20),0,.6,(0,0,255),2)
    for t,x,z,g,R,c,av,ys in e.sitios:
        p=(int((XM-x)/12),int((LZ+ZM-z)/12)); cv2.circle(im,p,int(R/12)+2,(0,0,255),1); cv2.putText(im,t,(p[0]+6,p[1]),0,.4,(255,0,0),1)
    cv2.imwrite("/tmp/hi/v%d.jpg"%k,im)
