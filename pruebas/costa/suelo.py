#!/usr/bin/env python3
"""Suelo pegado a la carretera (trozos de 100 m), la isla entera de lejos y la textura de distancia a la orilla."""
import numpy as np, json
from perfil import *
from scipy.ndimage import map_coordinates
D=np.load('/tmp/costa/perfil.npz',allow_pickle=True); H,G,HF,mn,PG,costa,V,enp=[D[k] for k in('H','G','HF','mn','PG','costa','V','enp')]; PG=float(PG); H=H.astype(float)
C=lambda *a:np.array(a,float)/255
lin=lambda c:np.where(c<=.04045,c/12.92,((np.maximum(c,0)+.055)/1.055)**2.4)
mez=lambda a,b,t:a+(b-a)*np.asarray(t)[...,None]
PAL=dict(arena=C(255,240,206),arena2=C(248,226,184),mojada=C(206,176,134),fondo=C(120,190,176),hierba=C(126,186,74),hierba2=C(164,200,92),seca=C(196,190,104),bosque=C(104,146,66),bosque2=C(140,170,84),hoja=C(160,134,88),
  des=C(232,152,104),des2=C(246,190,138),des3=C(212,122,84),roca_d=C(208,116,80),roca_d2=C(238,166,118),roca=C(176,166,156),roca2=C(142,136,136),roca3=C(204,192,174),tierra=C(150,112,76),losa=C(226,214,196),losa2=C(206,196,184),
  cal=C(238,230,214),piedra=C(200,184,158),canto=C(176,168,156),nieve=C(244,248,255),volc=C(112,96,100),volc2=C(84,72,80))
def color(x,z,h,ny,w,al,iz,dsh,strip=True):
    """color, roca, verde, natural (0 = pavimento). al = metros desde el arcén; dsh = metros hasta la orilla"""
    n1=fbm(x,z,60,111); n2=fbm(x,z,17,131,3); n3=ruido(x,z,240,151); P=PAL; e=np.zeros(x.shape+(3,)); ro=np.zeros(x.shape); ve=np.zeros(x.shape); na=np.ones(x.shape)
    emp=ss(.86,.66,ny); s_=lambda a,b,v:ss(a,b,v)
    def pon(k,c,r,v,p=None):
        nonlocal e,ro,ve,na
        q=w[...,k]; e=e+c*q[...,None]; ro=ro+r*q; ve=ve+v*q
        if p is not None: na=na-(1-p)*q
    aren=mez(mez(P['arena'],P['arena2'],s_(.35,.7,n1)),P["mojada"],s_(.75,.15,h)); hier=mez(mez(P['hierba'],P['hierba2'],s_(.3,.7,n1)),P['seca'],s_(.55,.8,n2)*.6)
    # playa y ciudad
    pas=(al<8.6)&iz; der=mez(hier,P['arena'],s_(9,4,al)*.0+s_(.62,.8,n2)*.35); c=np.where(iz[...,None],aren,der); c=np.where(pas[...,None],P['losa'],c); pd=(~iz)&(al<5); c=np.where(pd[...,None],P['losa'],c); pon(0,c,0*al,np.where(iz|pd,0,.9),np.where(pas|pd,0,1))
    ac=(~iz)&(al<62); c=np.where(iz[...,None],aren,np.where(ac[...,None],mez(P['losa2'],P['canto'],s_(.4,.7,n2)*.5),hier)); pas=(al<10.6)&iz; c=np.where(pas[...,None],P['losa'],c); pon(1,c,0*al,np.where(iz|ac,0,.9),np.where(pas|ac,0,1))
    pon(2,mez(hier,P['roca3'],s_(.8,.6,ny)),emp,.8*(1-emp))
    # desierto
    c=mez(mez(P['des'],P['des2'],s_(.35,.7,n1)),P['des3'],s_(.6,.85,n2)*.6); c=mez(c,mez(P['roca_d'],P['roca_d2'],s_(.3,.7,n2)),emp); pon(3,c,emp,0*al)
    # montaña
    c=mez(mez(P['hierba'],P['bosque2'],s_(.3,.7,n1)),P['seca'],s_(.5,.8,n2)*.5); r=mez(mez(P['roca'],P['roca3'],s_(.3,.7,n1)),P['roca2'],s_(.5,.8,n2)*.8); c=mez(c,r,np.maximum(emp,s_(.62,.75,n2)*.5)); c=mez(c,P['tierra'],s_(3.2,1.9,al)*.8); pon(4,c,np.maximum(emp,s_(.62,.75,n2)*.5),(1-emp)*.8)
    # bosque
    c=mez(mez(P['bosque'],P['bosque2'],s_(.3,.65,n1)),P['hoja'],s_(.5,.75,n2)*.65); c=mez(c,P['tierra'],s_(3,1.5,al)*.6); c=mez(c,mez(P['canto'],P['mojada'],s_(1.5,.3,h)),s_(3.4,1.9,h)); c=mez(c,P['roca'],emp); pon(5,c,emp,(1-emp)*s_(1.9,3.4,h))
    # flores: el dibujo de las hileras lo hace el shader (verde > 1)
    cam=((al>7)&(al<np.where(iz,np.maximum(dsh-9,9),62))); c=mez(hier,P['roca3'],emp); pon(6,c,emp,np.where(cam,2.0,(1-emp)*1.))
    # pueblo
    pv=al<2.4; c=mez(mez(P['seca'],P['hierba'],s_(.3,.65,n1)),P['piedra'],np.maximum(emp,s_(3.4,2.2,al))); mu=(iz&(al<10)&(h>1.5)&(h<9)); pon(7,c,emp,(1-emp)*.8*(1-pv),np.where(pv,0,1))
    if strip:
        PU=D['PUERTO']; 
    return e,np.clip(ro,0,1),ve,np.clip(na,0,1)
MAL=[]          # (grupo,k,material,v,n,uv,uv2,c,i)
def mete(gr,k,mat,v,n,u,u2,c,i): MAL.append((gr,k,mat,np.asarray(v,np.float32),np.asarray(n,np.float32),np.asarray(u,np.float32),np.asarray(u2,np.float32),np.asarray(c,np.float32),np.asarray(i,np.int32)))
def guarda(nom):
    cab=[];pos=0
    with open(f'/tmp/costa/{nom}.bin','wb') as f:
        for gr,k,mat,v,n,u,u2,c,i in MAL:
            cab.append(dict(grupo=gr,k=int(k),mat=mat,nv=len(v),ni=len(i),pos=pos))
            for a in(v,n,u,u2,c,i): b=a.tobytes(); f.write(b); pos+=len(b)
    json.dump(cab,open(f'/tmp/costa/{nom}.json','w')); print(nom,len(cab),'mallas',sum(len(m[8]) for m in MAL)//3,'triángulos',pos//1024,'KB')
if __name__=='__main__':
    I,L=np.meshgrid(np.arange(N),LC,indexing='ij'); X=PT[:,None]+IZ[:,None]*L[...,None]; x,z=X[...,0],X[...,1]
    # normales a partir de la rejilla (cerrada)
    d1=np.stack([np.roll(x,-1,0)-np.roll(x,1,0),np.roll(H,-1,0)-np.roll(H,1,0),np.roll(z,-1,0)-np.roll(z,1,0)],-1); p=np.stack([x,H,z],-1); d2=np.gradient(p,axis=1); nn=np.cross(d1,d2); nn/=np.linalg.norm(nn,axis=-1)[...,None]; nn*=np.sign(nn[...,1:2]+1e-9)
    al=np.abs(L)-OFF[:,None]-R; iz=L>0; dsh=costa[:,None]-L; co,ro,ve,na=color(x,z,H,nn[...,1],np.repeat(ZW[:,None],NC,1),al,iz,dsh)
    # sombra de contacto: más oscuro al pie de paredes y en los huecos
    tu=np.maximum(D['TUN1'],D['TUN2'])[:,None]>.5; q=tu&(np.abs(L)>12.5)&(np.abs(L)<15.5); co[q]=PAL['canto']; ve[q]=0; ro[q]=np.minimum(ro[q],0)
    q=(D['PUERTO'][:,None]>.4)&(al>.01)&((iz&(al<20))|(~iz&(al<10))); co[q]=PAL['losa']; ve[q]=0; na[q]=0; q=q&(ro>0); ro[q]=0
    lap=gf2(H,(1.2,1.2))-H; ao=np.clip(1-np.clip(lap,0,6)*.09,.6,1)*np.clip(1+np.clip(-lap,0,3)*.03,1,1.08); ro=np.where(np.abs(np.abs(L)-OFF[:,None])<=R+np.where(OFF[:,None]>.01,1.95,.01),-(zi[:,None]+1)/10.,ro); co=lin(np.clip(co*ao[...,None],0,1))
    lt=np.where(OFF[:,None]>.01,np.abs(L)-OFF[:,None],L)
    np.savez('/tmp/costa/franja.npz',nn=nn.astype(np.float32),co=co.astype(np.float32))
    PASOS=20; nT=int(np.ceil(N/PASOS)); print('trozos',nT); p0,p1=[float(v) for v in M['puente']]; tot=0
    for k in range(nT):
        a=k*PASOS; b=min(a+PASOS,N); fil=np.arange(a,b+1); f=fil%N; sr=fil*PASO
        tab=(s[a]>=p0+70)&(s[min(b,N-1)]<=p1-70)          # solo tablero: va con el puente
        if tab: continue
        # columnas que hacen falta
        hh=H[f]; cc=np.concatenate([co[f],np.minimum(ro[f],0)[...,None]*6],-1); q=[0]
        while q[-1]<NC-1:
            j=q[-1]+1
            while j+1<NC:
                m=np.arange(q[-1]+1,j+1); t=(LC[m]-LC[q[-1]])/(LC[j+1]-LC[q[-1]]); e=np.abs(hh[:,m]-(hh[:,q[-1]][:,None]*(1-t)+hh[:,j+1][:,None]*t)).max(); ec=np.abs(cc[:,m]-(cc[:,q[-1]][:,None,:]*(1-t[:,None])+cc[:,j+1][:,None,:]*t[:,None])).max()
                if e>.12 or ec>.05 or abs(LC[j])in(12,14) or (LC[j]==0 and OFF[f].max()>.01) or LC[j+1]-LC[q[-1]]>26: break
                j+=1
            q.append(j)
        q=np.array(q); nc=len(q); ee=(hh[:,q[0]],); pv=p[f][:,q].copy(); 
        # faldón por la derecha
        pv0=pv[:,:1].copy(); pv0[...,1]-=9; pv=np.concatenate([pv0,pv],1); g=lambda A:np.concatenate([A[f][:,q][:,:1],A[f][:,q]],1); nv=pv.shape[1]; uv2=np.stack([np.repeat(sr[:,None],nv,1),g(lt)],-1); uv=np.stack([g(ro),g(ve)],-1); col=np.concatenate([g(co),g(na)[...,None]],-1)
        # nunca dibujar lo que queda muy por debajo del agua
        r,c=np.meshgrid(np.arange(len(f)-1),np.arange(nv-1),indexing='ij'); A=r*nv+c; hv=pv[...,1]; ok=np.maximum.reduce([hv[:-1,:-1],hv[1:,:-1],hv[:-1,1:],hv[1:,1:]])>-1.2; A=A[ok]
        # la diagonal, por donde dobla menos
        h00,h01,h10,h11=[hv[:-1,:-1][ok],hv[:-1,1:][ok],hv[1:,:-1][ok],hv[1:,1:][ok]]; fl=np.abs(h00-h11)<np.abs(h01-h10); T1=np.where(fl[:,None],np.stack([A,A+nv,A+nv+1,A,A+nv+1,A+1],1),np.stack([A,A+nv,A+1,A+1,A+nv,A+nv+1],1))
        v=pv.reshape(-1,3); T=T1.reshape(-1,3); u=np.unique(T); re=np.full(len(v),-1); re[u]=np.arange(len(u)); T=re[T]; v=v[u]; nr=g(nn).reshape(-1,3)[u]
        fn=np.cross(v[T[:,1]]-v[T[:,0]],v[T[:,2]]-v[T[:,0]]); T=np.where((fn[:,1]>0)[:,None],T[:,[0,2,1]],T)          # Godot: horario = de frente
        o=np.r_[v.mean(0)[0],0,v.mean(0)[2]].round(); tot+=len(T); mete('suelo',k,'suelo',v-o,nr,uv.reshape(-1,2)[u],uv2.reshape(-1,2)[u]-[a*PASO,0],col.reshape(-1,4)[u],T.ravel()); MAL[-1]=MAL[-1][:2]+(f'suelo|{o[0]:.0f}|{o[2]:.0f}|{a*PASO:.0f}',)+MAL[-1][3:]
    print('triángulos por trozo',tot/nT)
    # ------------------------------------------------ isla de lejos
    from scipy.ndimage import minimum_filter
    Gm=minimum_filter(G,9); nz,nx=G.shape; arb=cKDTree(PT); Zs=np.stack([gf(ZW[:,k],22,mode='wrap') for k in range(8)],1)
    TT=40; kk=0; tot=0
    for tz in range(0,nz-1,TT):
        for tx in range(0,nx-1,TT):
            sub=G[tz:tz+TT+1,tx:tx+TT+1]
            if sub.max()<.3: continue
            xx=mn[0]+(tx+np.arange(sub.shape[1]))*PG; zz=mn[1]+(tz+np.arange(sub.shape[0]))*PG; XX,ZZ=np.meshgrid(xx,zz); d,j=arb.query(np.stack([XX.ravel(),ZZ.ravel()],1)); pu=(np.abs(s[j]-(p0+p1)/2)<(p1-p0)/2+150).any() or (d>250).any() and (((np.stack([XX.ravel(),ZZ.ravel()],1)-PT[j])*IZ[j]).sum(1)[d>250]>0).any()
            st=2 if pu and d.min()<700 else 4; gx=np.arange(0,sub.shape[1],st);gz=np.arange(0,sub.shape[0],st); gx=np.r_[gx,sub.shape[1]-1] if gx[-1]!=sub.shape[1]-1 else gx; gz=np.r_[gz,sub.shape[0]-1] if gz[-1]!=sub.shape[0]-1 else gz
            XX,ZZ=np.meshgrid(xx[gx],zz[gz]); h=sub[np.ix_(gz,gx)].copy().astype(float); Q=np.stack([XX.ravel(),ZZ.ravel()],1); d,j=arb.query(Q); lat=((Q-PT[j])*IZ[j]).sum(1).reshape(h.shape); d=d.reshape(h.shape); j=j.reshape(h.shape)
            ggz,ggx=np.gradient(G[tz:tz+TT+1,tx:tx+TT+1].astype(float),PG); ggx=ggx[np.ix_(gz,gx)];ggz=ggz[np.ix_(gz,gx)]; n=np.stack([-ggx,np.ones_like(ggx),-ggz],-1); n/=np.linalg.norm(n,axis=-1)[...,None]
            enb=(s[j]>p0+40)&(s[j]<p1-40); baja=np.where(~enb&(d<128),np.where(lat>-85,-7-np.maximum(h,0)*0,-7*ss(-112,-88,lat)-1.2),0); hm=Gm[tz:tz+TT+1,tx:tx+TT+1][np.ix_(gz,gx)]; h=np.where(~enb&(d<128)&(lat>0),-9,np.where(~enb&(d<128)&(lat>-88),np.minimum(hm,h)-7,h+baja))
            w=Zs[j]; e,ro_,ve_,na_=color(XX,ZZ,h,n[...,1],w,np.full(h.shape,90.),lat>0,np.full(h.shape,90.),False)
            # volcán: roca morada arriba y nieve en la boca; laderas verdes
            rv=np.hypot(XX-V[0],ZZ-V[1]); nn1=fbm(XX,ZZ,150,161); t=ss(150,300,h+nn1*90-45); verde=mez(PAL['bosque'],PAL['hierba'],ss(.3,.7,nn1)); e=mez(e,verde,ss(70,170,h)*(1-w[...,3]*.6)*(1-ss(.8,.6,n[...,1]))); e=mez(e,mez(PAL['volc'],PAL['volc2'],ss(.3,.7,fbm(XX,ZZ,60,171))),t); e=mez(e,PAL['nieve'],ss(395,440,h+nn1*70-35)); ro_=np.maximum(ro_,t); ve_=np.clip(ve_,0,1)*(1-t)
            e=np.where((h<2.6)[...,None]&(h>-3)[...,None],PAL['arena'],e); ve_=np.where(h<2.6,0,ve_)
            hr=h.copy(); v=np.stack([XX,h,ZZ],-1); nr,nc=h.shape; r,c=np.meshgrid(np.arange(nr-1),np.arange(nc-1),indexing='ij'); A=r*nc+c; m=np.maximum.reduce([h[:-1,:-1],h[1:,:-1],h[:-1,1:],h[1:,1:]])>-1; A=A[m]
            if len(A)==0: continue
            T=np.stack([A,A+1,A+nc,A+1,A+nc+1,A+nc],1).reshape(-1,3); vv=v.reshape(-1,3); NN=n.reshape(-1,3); CO=np.concatenate([lin(np.clip(e,0,1)),na_[...,None]*0+1],-1).reshape(-1,4); UU=np.stack([ro_,ve_],-1).reshape(-1,2)
            # faldones en los bordes de la baldosa
            bor=[np.arange(nc),(nr-1)*nc+np.arange(nc),np.arange(nr)*nc,np.arange(nr)*nc+nc-1]; b0=len(vv); ex=[];
            for q in bor:
                b=len(vv); vb=vv[q].copy(); vb[:,1]-=14; vv=np.vstack([vv,vb]);NN=np.vstack([NN,NN[q]]);CO=np.vstack([CO,CO[q]]);UU=np.vstack([UU,UU[q]])
                for t0 in range(len(q)-1):
                    if max(vv[q[t0],1],vv[q[t0+1],1])>0: ex+=[[q[t0],q[t0+1],b+t0],[q[t0+1],b+t0+1,b+t0],[q[t0+1],q[t0],b+t0],[b+t0+1,q[t0+1],b+t0]]
            if ex: T=np.vstack([T,np.array(ex)])
            u=np.unique(T); re=np.full(len(vv),-1); re[u]=np.arange(len(u)); T=re[T]; v=vv[u]; fn=np.cross(v[T[:,1]]-v[T[:,0]],v[T[:,2]]-v[T[:,0]]); nb=len(np.stack([A,A],1)); o=np.r_[v.mean(0)[0],0,v.mean(0)[2]].round(); T2=T.copy(); pl=np.abs(fn[:,1])>1e-6; T2[pl&(fn[:,1]>0)]=T2[pl&(fn[:,1]>0)][:,[0,2,1]]
            mete('lejos',kk,f'suelo|{o[0]:.0f}|{o[2]:.0f}|0',v-o,NN[u],UU[u],np.tile([[0,-500.]],(len(u),1)),CO[u],T2.ravel()); kk+=1; tot+=len(T)
    print('isla',kk,'baldosas',tot,'triángulos')
    guarda('suelo')
    # ------------------------------------------------ distancia a la orilla (para el agua), exacta y en coma flotante
    SD=np.load('/tmp/costa/sd.npy'); nz2,nx2=SD.shape; pol=PT+IZ*costa[:,None]; dn=np.concatenate([pol+(np.roll(pol,-1,0)-pol)*f for f in np.arange(0,1,.2)]); pa=5.0
    qx,qz=np.meshgrid(mn[0]+(np.arange(nx2)+.5)*pa,mn[1]+(np.arange(nz2)+.5)*pa); dd=cKDTree(dn).query(np.stack([qx.ravel(),qz.ravel()],1),distance_upper_bound=140)[0].reshape(nz2,nx2); dd=np.minimum(dd,140)
    from matplotlib.path import Path
    den=Path(pol).contains_points(np.stack([qx.ravel(),qz.ravel()],1)).reshape(nz2,nx2); S2=np.where(den,-dd,dd)
    for x,z,ra,al_ in D['isl']:
        r_=np.hypot(qx-x,qz-z); m=r_<ra*4+140; h=map_coordinates(HF,[(qz[m]-mn[1])/PG,(qx[m]-mn[0])/PG],order=1); S2[m]=np.minimum(S2[m],np.where(h>0,-3.,np.maximum(r_[m]-ra,.5)))
    S2=gf2(np.clip(S2,-10,128),.7); np.save('/tmp/costa/orilla.npy',S2.astype(np.float16)); print('orilla',S2.shape,mn)
    # ------------------------------------------------ datos para el juego
    cel=16.; cx,cz=np.ceil((np.array([nx,nz])*PG)/cel).astype(int); qx,qz=np.meshgrid(mn[0]+(np.arange(cx)+.5)*cel,mn[1]+(np.arange(cz)+.5)*cel); dd,jj=arb.query(np.stack([qx.ravel(),qz.ravel()],1)); cer=np.where(dd<132,jj,-1)
    np.savez('/tmp/costa/juego.npz',cer=cer.astype(np.int32),cx=cx,cz=cz,cel=cel)
