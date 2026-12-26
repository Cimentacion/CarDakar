"""Atlas de tiendas, rótulos, tren, carpas y farolillos. Tipografías libres (OFL): Dela Gothic One, Reggae One, Yuji Boku."""
import json,math,random,numpy as np,cv2
from PIL import Image,ImageDraw,ImageFont
from pincel import Lienzo,mez,tinte,g
W=2048; A=np.zeros((W,W,4),np.uint8); UV={}
F=lambda n,t:ImageFont.truetype('/tmp/fu/%s.ttf'%n,t)
def texto(im,t,caja,c,f='dela',vert=False,borde=None):
    x0,y0,x1,y1=caja; im=Image.fromarray(im); d=ImageDraw.Draw(im)
    if vert:
        n=len(t); s=int(min((x1-x0),(y1-y0)/n)); q=F(f,int(s*.94))
        for i,ch in enumerate(t):
            b=d.textbbox((0,0),ch,font=q); cx=(x0+x1)/2-(b[0]+b[2])/2; cy=y0+(i+.5)*(y1-y0)/n-(b[1]+b[3])/2; ch='丨' if ch=='ー' else ch; d.text((cx,cy),ch,font=q,fill=tuple(c)+(255,),stroke_width=borde[0] if borde else 0,stroke_fill=tuple(borde[1])+(255,) if borde else None)
    else:
        s=y1-y0
        while True:
            q=F(f,int(s)); b=d.textbbox((0,0),t,font=q)
            if b[2]-b[0]<=x1-x0 and b[3]-b[1]<=y1-y0 or s<8: break
            s*=.95
        d.text(((x0+x1)/2-(b[0]+b[2])/2,(y0+y1)/2-(b[1]+b[3])/2),t,font=q,fill=tuple(c)+(255,),stroke_width=borde[0] if borde else 0,stroke_fill=tuple(borde[1])+(255,) if borde else None)
    return np.array(im)
def pon(nom,x,y,im):
    h,w=im.shape[:2]; A[y:y+h,x:x+w]=im; m=1.0; UV[nom]=[(x+m)/W,(y+m)/W,(x+w-m)/W,(y+h-m)/W]
def R(L,x,y,w,h,c,a=1.): L.c.rectangle(x,y,w,h); L.col(c,a); L.c.fill()
def shoji(w,h,sem,calido=True):
    L=Lienzo(w,h,(66,44,38)); n=6; q=w/n
    for i in range(n):
        x=i*q+5; R(L,x,8,q-10,h-16,(48,30,28)); c=(255,240,200) if calido else (226,230,232); R(L,x+6,14,q-22,h*.72,c); R(L,x+6,14,q-22,h*.2,mez(c,(190,170,150),.45))
        for k in range(1,3): R(L,x+6+(q-22)*k/3-1.5,14,3,h*.72,(92,62,48))
        for k in range(1,5): R(L,x+6,14+h*.72*k/5-1.5,q-22,3,(92,62,48))
        R(L,x+6,14+h*.72+6,q-22,h*.28-32,(120,84,60)); R(L,x+6,14+h*.72+6,q-22,4,(168,124,88))
    return L.rgba()
def koshi(w,h):
    L=Lienzo(w,h,(40,28,30)); R(L,0,0,w,h*.5,(255,214,140)); R(L,0,h*.5,w,h*.5,(214,160,100)); 
    for i in range(0,w,11): R(L,i,0,6,h,(70,44,38)); R(L,i,0,1.6,h,(140,98,74))
    for y in(0,.33,.66,.97): R(L,0,y*h-5,w,12,(58,36,34)); R(L,0,y*h-5,w,3,(140,98,74))
    return L.rgba()
def tienda(w,h,sem):
    r=random.Random(sem); L=Lienzo(w,h,(58,40,38)); R(L,8,0,w-16,h-12,(255,226,160)); R(L,8,0,w-16,h*.20,(150,96,70))
    n=[4,5,3,4][sem%4]
    for k in range(3):          # estantes con género
        y=h*(.36+.19*k); R(L,8,y,w-16,7,(120,76,54)); x=14
        while x<w-26:
            a=r.uniform(12,30); al=r.uniform(16,36); c=r.choice([(214,60,48),(245,180,50),(70,140,90),(60,110,180),(240,240,230),(230,120,60),(150,80,160),(250,214,120)]); 
            if x+a>w-14: break
            if sem%2: L.c.arc(x+a/2,y-a*.42,a*.45,0,6.3); L.col(c); L.c.fill(); L.c.arc(x+a*.38,y-a*.55,a*.14,0,6.3); L.col(mez(c,(255,255,255),.6)); L.c.fill()
            else: R(L,x,y-al,a,al,c); R(L,x,y-al,a*.28,al,mez(c,(255,255,255),.4)); R(L,x+a*.35,y-al*.6,a*.4,al*.25,(255,250,230))
            x+=a+r.uniform(1,6)
    R(L,8,h*.78,w-16,h*.22-12,(106,66,48))
    for i in range(1,12): R(L,8+i*(w-16)/12,h*.78,2.5,h*.22-12,(64,40,34))
    for i in range(n+1): R(L,i*(w-14)/n,0,14,h,(74,46,38)); R(L,i*(w-14)/n,0,4,h,(150,104,78))
    for i in range(n): x=i*(w-14)/n+20; L.pol([(x,h*.25),(x+34,h*.25),(x+10,h*.74),(x-6,h*.74)],(255,255,255),.22)
    R(L,0,h-12,w,12,(120,120,124)); return L.rgba()
def alta(w,h,sem):
    L=Lienzo(w,h,(238,230,212) if sem else (104,70,54))
    if not sem:
        for i in range(0,w,26): R(L,i,0,2,h,(66,42,38))
    for i in range(3):
        x=w*(.06+.32*i); R(L,x-7,h*.14,w*.25+14,h*.56,(66,42,38)); R(L,x,h*.17,w*.25,h*.50,(250,232,190) if (i+sem)%3 else (96,130,156)); R(L,x,h*.17,w*.25,h*.12,(120,100,96),.55)
        for k in range(1,4): R(L,x+w*.25*k/4-2,h*.17,4,h*.5,(84,54,46))
        R(L,x,h*.42,w*.25,4,(84,54,46))
    R(L,0,h*.70,w,8,(150,104,78))
    for i in range(0,w,16): R(L,i,h*.72,5,h*.2,(84,54,46))
    R(L,0,h*.90,w,10,(66,42,38)); return L.rgba()
def noren(w,h,c,t):
    L=Lienzo(w,h); n=5; q=w/n
    for i in range(n):
        d=6*math.sin(i*1.7); L.pol([(i*q+2,0),((i+1)*q-2,0),((i+1)*q-5+d*.3,h-8+d),(i*q+5+d*.3,h-6-d*.5)],c); L.pol([(i*q+2,0),(i*q+q*.22,0),(i*q+q*.18,h-8),(i*q+5,h-6)],mez(c,(255,255,255),.25)); L.pol([((i+1)*q-q*.2,0),((i+1)*q-2,0),((i+1)*q-5,h-8),((i+1)*q-q*.16,h-8)],mez(c,(20,20,60),.35))
    R(L,0,0,w,7,(110,76,54)); return texto(L.rgba(),t,(w*.08,h*.16,w*.92,h*.86),(255,252,240),'yuji')
def cartel(w,h,fondo,t,c,f='dela',marco=(70,44,38)):
    L=Lienzo(w,h,marco); R(L,7,7,w-14,h-14,fondo); R(L,7,7,w-14,h*.12,mez(fondo,(255,255,255),.35)); return texto(L.rgba(),t,(22,16,w-22,h-16),c,f)
def vertical(w,h,fondo,t,c,f='dela',tela=False):
    L=Lienzo(w,h)
    if tela: L.pol([(10,4),(w-6,8),(w-12,h*.5),(w-4,h-8),(8,h-3)],fondo); L.pol([(10,4),(28,5),(24,h-4),(8,h-3)],mez(fondo,(255,255,255),.35)); L.pol([(w-26,7),(w-6,8),(w-12,h*.5),(w-4,h-8),(w-24,h-6)],mez(fondo,(30,20,70),.25)); R(L,2,0,6,h,(60,60,66))
    else: R(L,4,2,w-8,h-4,(60,38,36)); R(L,11,9,w-22,h-18,fondo); R(L,11,9,8,h-18,mez(fondo,(255,255,255),.5))
    return texto(L.rgba(),t,(20,16,w-20,h-18),c,f,True)
def farolillo(w,h,t,c=(222,52,40)):
    L=Lienzo(w,h); cx=w/2; R(L,cx-22,8,44,16,(30,24,30)); R(L,cx-22,h-26,44,16,(30,24,30))
    for i in range(12):
        y=22+i*(h-50)/12; u=(i+.5)/12*2-1; a=(w*.46)*math.sqrt(max(.12,1-u*u*.78)); R(L,cx-a,y,a*2,(h-50)/12+1,c); R(L,cx-a,y,a*.5,(h-50)/12+1,mez(c,(255,190,120),.55)); R(L,cx+a*.55,y,a*.45,(h-50)/12+1,mez(c,(90,10,60),.45)); R(L,cx-a,y,a*2,2.4,mez(c,(80,0,20),.5))
    return texto(L.rgba(),t,(w*.22,h*.2,w*.78,h*.8),(255,250,230),'yuji',True)
def maquina(w,h,c):
    L=Lienzo(w,h,mez(c,(20,20,40),.35)); R(L,5,4,w-10,h-10,c); R(L,12,14,w-24,h*.50,(240,250,255)); r=random.Random(int(c[0]))
    for j in range(3):
        for i in range(6): x=16+i*(w-32)/6; q=r.choice([(214,50,50),(60,120,200),(60,160,90),(245,190,50),(120,70,50)]); R(L,x,22+j*h*.155,(w-32)/6-4,h*.115,q); R(L,x,22+j*h*.155,3,h*.115,(255,255,255),.7); R(L,x,22+j*h*.155+h*.12,(w-32)/6-4,4,(200,60,60))
    R(L,12,h*.60,w-24,h*.09,mez(c,(255,255,255),.6)); R(L,w-34,h*.62,16,h*.05,(30,30,40)); R(L,18,h*.76,w-36,h*.12,(24,24,34)); return texto(L.rgba(),'つめたい',(16,int(h*.605),w-40,int(h*.68)),(40,80,170))
def tren(w,h,franja,base,largo=True):
    L=Lienzo(w,h,base); R(L,0,0,w,h*.10,mez(base,(150,170,200),.6)); R(L,0,h*.10,w,6,(255,255,255)); R(L,0,h*.62,w,h*.12,franja); R(L,0,h*.77,w,h*.03,franja); R(L,0,h*.86,w,h*.14,(92,96,116)); n=18 if largo else 9
    for i in range(n):
        x=w*(.055+.89*i/n); a=w*.89/n*(.62 if largo else .74); L.c.rectangle(x,h*.26,a,h*.26); L.col((38,52,78)); L.c.fill(); L.pol([(x+a*.1,h*.26),(x+a*.5,h*.26),(x+a*.25,h*.52),(x,h*.52)],(150,196,228),.75); R(L,x,h*.52,a,4,(170,180,196))
    for x in(.012,.957): R(L,w*x,h*.2,w*.03,h*.62,mez(base,(140,150,170),.35)); R(L,w*x+5,h*.26,w*.03-10,h*.22,(38,52,78))
    return L.rgba()
def koi(w,h,c):
    L=Lienzo(w,h); cl=mez(c,(255,255,255),.45); L.pol([(0,h*.12),(w*.25,h*.04),(w*.6,h*.14),(w*.80,h*.32),(w,h*.02),(w*.93,h*.5),(w,h*.98),(w*.80,h*.68),(w*.6,h*.86),(w*.25,h*.96),(0,h*.88)],c)
    L.pol([(w*.04,h*.60),(w*.6,h*.62),(w*.8,h*.54),(w*.6,h*.86),(w*.25,h*.96),(0,h*.88)],(250,246,236))
    for i in range(9):
        for j in range(5): x=w*(.24+.062*i+(.03 if j%2 else 0)); y=h*(.16+.14*j); q=h*.11*(1-i*.05); L.c.set_line_width(4); L.col(cl); L.c.arc(x,y,q,-1.4,1.4); L.c.stroke()
    L.pol([(0,h*.10),(w*.12,h*.05),(w*.17,h*.5),(w*.12,h*.95),(0,h*.9)],cl); L.c.arc(w*.085,h*.33,h*.17,0,6.3); L.col((255,255,255)); L.c.fill(); L.c.arc(w*.078,h*.33,h*.09,0,6.3); L.col((20,20,30)); L.c.fill(); return L.rgba()
if __name__=='__main__':
    pon('shoji',0,0,shoji(512,256,1)); pon('koshi',512,0,koshi(512,256)); pon('tienda0',1024,0,tienda(512,256,0)); pon('tienda1',1536,0,tienda(512,256,1))
    pon('tienda2',0,256,tienda(512,256,2)); pon('tienda3',512,256,tienda(512,256,3)); pon('alta0',1024,256,alta(512,256,0)); pon('alta1',1536,256,alta(512,256,1))
    for i,(c,t) in enumerate((((36,60,120),'あおかわ'),((190,44,40),'ラーメン'),((52,104,72),'お茶処'),((96,52,110),'そば処'))): pon('noren%d'%i,i*512,512,noren(512,128,c,t))
    pon('tren',0,640,tren(2048,256,(38,92,190),(246,248,252)))
    pon('cercanias',0,896,tren(1024,256,(250,240,220),(228,92,44),False)); pon('maq0',1024,896,maquina(128,256,(214,40,44))); pon('maq1',1152,896,maquina(128,256,(236,242,250))); pon('farol',1280,896,farolillo(128,256,'祭'))
    for i,(c,t,k) in enumerate((((214,40,44),'大売出し',(255,250,230)),((28,96,180),'速さ命',(255,240,120)),((250,206,60),'青川祭り',(190,30,40)),((40,140,90),'新茶入荷',(255,255,240)))): pon('nobori%d'%i,1408+i*128,896,vertical(128,256,c,t,k,'reggae',True))
    pon('farol2',1920,896,farolillo(128,256,'酒',(246,236,214)))
    for i,c in enumerate(((40,48,70),(206,50,46),(44,110,190))): pon('koi%d'%i,0,1152+128*i,koi(512,128,c))
    S=(((250,240,214),'青川食堂',(150,30,30),'yuji'),((190,40,38),'中華そば',(255,226,90),'reggae'),((28,70,130),'青川自転車',(255,255,255),'dela'),((248,248,240),'たばこ',(200,40,40),'dela'),((60,42,38),'温泉まんじゅう',(250,214,130),'yuji'),((44,120,84),'お茶の青川園',(255,255,240),'yuji'),((250,200,50),'スーパーあお',(40,60,150),'dela'),((240,240,244),'青川写真館',(30,40,60),'yuji'),((214,60,110),'カラオケ',(255,255,255),'reggae'))
    for i,(b,t,c,f) in enumerate(S): pon('cartel%d'%i,512+512*(i%3),1152+128*(i//3),cartel(512,128,b,t,c,f))
    for i,(b,t,c) in enumerate((((250,240,214),'寿司',(30,40,70)),((200,40,40),'居酒屋',(255,240,200)),((30,60,110),'本屋',(255,255,255)),((250,244,226),'銭湯',(40,90,170)),((60,42,38),'骨董',(240,200,120)),((40,110,80),'薬局',(255,255,255)),((250,196,40),'電器',(190,30,40)),((236,236,240),'理容',(40,60,150)))): pon('vert%d'%i,i*128,1536,vertical(128,256,b,t,c))
    L=Lienzo(256,256); L.c.arc(128,128,122,0,6.3); L.col((255,255,255)); L.c.fill(); L.c.arc(128,128,114,0,6.3); L.col((206,34,40)); L.c.fill(); L.c.arc(128,128,84,0,6.3); L.col((255,255,255)); L.c.fill(); pon('limite',1024,1536,texto(L.rgba(),'最高',(62,80,194,176),(28,70,170)))
    pon('ruta',1280,1536,texto(texto(cartel(512,256,(24,72,168),' ',(255,255,255),'dela',(250,250,255)),'青川谷',(40,28,300,130),(255,255,255)),'速度無制限',(40,150,470,226),(255,255,255)))
    pon('placa',1792,1536,texto(cartel(256,256,(28,60,64),' ',(0,0,0),'yuji',(214,164,60)),'青川大社',(70,24,186,232),(244,204,96),'yuji',True))
    L=Lienzo(2048,256,(214,36,40))
    for i in range(128):
        for j in range(2): R(L,i*32+(j%2)*16-16,j*16,16,16,(255,255,255)); R(L,i*32+(j%2)*16-16,224+j*16,16,16,(255,255,255))
    pon('meta',0,1792,texto(L.rgba(),'ゴール　青川谷　ゴール　完走　ゴール',(60,48,1988,208),(255,250,235),'dela',borde=(6,(40,20,60))))
    im=A.copy(); g('cosas',im); json.dump(UV,open('/tmp/valle/uv.json','w'))
    a=im.astype(np.float32); al=a[...,3:]/255; cv2.imwrite('/tmp/valle/p.jpg',(a[...,2::-1]*al+np.array([190,150,110])*(1-al)).astype(np.uint8))
