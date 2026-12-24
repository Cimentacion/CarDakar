"""Bici de carretera antigua con cesta y barras de pan; el abuelo (tirantes, sombrero de paja a la espalda) y el nieto agarrado a él"""
from gente import *
R=.335; ZD,ZT=.52,-.49; PED=(0,.275,-.05)          # ruedas y eje de los pedales
CU=(0,.90,.355); SI=(0,.93,-.185)                # dirección y sillín
AZ=C(30,72,74); CR=(.80,.81,.83)
MANI=[(-.215,1.005,.355),(-.205,1.02,.43),(-.10,1.035,.415),(0,1.04,.405),(.10,1.035,.415),(.205,1.02,.43),(.215,1.005,.355)]
def cuadro(p,fino=True):
    t=.0155; d=caps(p,(0,.335-.06,-.05),(0,.86,-.17),t); d=u(d,caps(p,(0,.275,-.05),(0,.70,.375),t+.002),.008); d=u(d,caps(p,(0,.80,-.155),(0,.80,.352),t),.008); d=u(d,caps(p,(0,.66,.384),(0,.845,.345),.019),.006); d=u(d,caps(p,(-.035,.275,-.05),(.035,.275,-.05),.024),.006)
    for l in(1,-1): d=u(d,cadena(p,[(l*.02,.275,-.08,.0105),(l*.055,.31,-.33,.010),(l*.062,R,ZT,.0085)],.004),.004); d=u(d,caps(p,(l*.018,.80,-.155),(l*.060,R,ZT),.0085),.006)
    d=u(d,caps(p,(-.03,.60,-.255),(.03,.60,-.255),.007),.004)
    if fino: d=bulto(d,np.abs(p[...,1]-.80+.0)-.03,.004,.0)
    return d
def pinta_cuadro(p,n):
    c,g=chapa(p*V(2,2,2),n,AZ,.25,.35,.47,3,.2,.5); y,z=p[...,1],p[...,2]; dt=caps(p,(0,.275,-.05),(0,.70,.375),.0175); t=(p-V(0,.275,-.05))@(V(0,.425,.425)/F(.601)); c,g=mezcla(c,g,(dt<.004)*((np.abs(t-.17)<.006)|(np.abs(t-.43)<.006)),C(224,206,150),.4); c,g=mezcla(c,g,(np.abs(y-.80)<.03)*((np.abs(z-.30)<.007)|(np.abs(z+.10)<.007)),C(224,206,150),.4)
    s=np.where(p[...,0]>0,-1,1); a=V(0,.7071,.7071); q=p-V(0,.4875,.1625); c,g=mezcla(c,g,(dt<.004)*rotulo(-(q@a)*np.where(p[...,0]>0,1,-1),(q@V(0,.7071,-.7071)),'PIÑONCITO',.022),C(232,216,164),.4); return c,g
def sillin(p,fino=True):
    d=u(elip(p,(0,.955,-.235),(.085,.030,.075)),caps(p,(0,.958,-.20),(0,.950,-.055),.034,.018),.05); d=res(d,elip(p,(0,.925,-.19),(.06,.028,.12)),.02); d=np.minimum(d,caps(p,(0,.80,-.155),(0,.93,-.185),.0135)); e=esp(p)
    for k in range(3): d=np.minimum(d,toro(p,(.045,.905-.0+.012*k-.012,-.255),(0,1,0),.017,.0045)); d=np.minimum(d,toro(p,(-.045,.893+.012*k,-.255),(0,1,0),.017,.0045))
    # portaequipajes con su asiento de tabla para el niño
    d=np.minimum(d,ext(caja2(p[...,0],p[...,2]+.47,.075,.165,.03),p[...,1]-.725,.008)); d=np.minimum(d,caja(p,(0,.748,-.47),(.085,.016,.15),.018))
    for l in(1,-1): d=np.minimum(d,caps(p,(l*.072,.72,-.40),(l*.064,R+.02,ZT),.006)); d=np.minimum(d,caps(p,(l*.072,.72,-.58),(l*.064,R+.02,ZT),.006)); d=np.minimum(d,caps(p,(l*.072,.72,-.33),(l*.02,.74,-.17),.006))
    return d
def pinta_sillin(p,n):
    c,g=cuero(p,n,(112,62,30),2); m=metal(p,n,(172,174,176),.8,2); k=(p[...,1]<.925)|((p[...,1]<.735)); t=(p[...,1]>.732)&(p[...,2]<-.31)&(p[...,1]<.80); c=np.where((k&~t)[...,None],m[0],c); g=np.where(k&~t,m[1],g); q=tela(p,n,C(126,44,38),4); return np.where(t[...,None],q[0]*(.85+.3*(np.sin(p[...,0]*220)>0))[...,None],c),np.where(t,q[1],g)
def platos(p,fino=True):
    x=p[...,0]; y=p[...,1]-PED[1]; z=p[...,2]-PED[2]; r=np.sqrt(y*y+z*z); a=np.arctan2(z,y); d=np.maximum(np.abs(x-.045)-.003,np.abs(r-.080)-.011+.004*np.cos(a*42)*(r>.08)); d=np.minimum(d,np.maximum(np.maximum(np.abs(x-.045)-.003,r-.078),np.abs(ang(a,5))*r-.012)); return np.minimum(d,cil(p,(.025,)+PED[1:],(.06,)+PED[1:],.020))
def cesta_d(p):
    q=p-V(0,.905,.585); k=1+.22*np.clip(q[...,1]/.24,0,1); return caja2(q[...,0]/k,q[...,2]/k,.170,.115,.05),q
def cesta(p,fino=True):
    d2,q=cesta_d(p); y=q[...,1]; w=np.abs(d2)-.007
    if fino:
        a=np.arctan2(q[...,2]/.115,q[...,0]/.17); s=np.where(np.abs(q[...,0])/.17>np.abs(q[...,2])/.115,q[...,2],q[...,0]); f=np.floor(y/.017); w=w-.0035*np.sin(s*170+f*np.pi)*np.abs(np.sin(y*np.pi/.017))**.5-.002+.003*np.abs(np.cos(y*np.pi/.017))
    d=np.maximum(np.maximum(w,-y),y-.235); d=np.minimum(d,np.maximum(d2,np.abs(y-.004)-.007)); b=np.sqrt(d2**2+(y-.238)**2)-.0125
    if fino: b=b-.002*np.sin((q[...,0]+q[...,2])*260+y*200)
    d=np.minimum(d,b); d=np.minimum(d,cadena(p,[(-.08,1.0,.46,.005),(-.10,1.03,.415,.006)],.002)); d=np.minimum(d,cadena(p,[(.08,1.0,.46,.005),(.10,1.03,.415,.006)],.002)); return d
def pinta_cesta(p,n):
    c,g=lleno(p,C(178,128,70),.16); d2,q=cesta_d(p); s=np.where(np.abs(q[...,0])/.17>np.abs(q[...,2])/.115,q[...,2],q[...,0]); f=np.floor(q[...,1]/.017); c=c*(.72+.28*np.sin(s*170+f*np.pi)+.30*ruido(p,60,3))[...,None]; return c,g
PAN=[((-.105,.93,.60),(-.135,1.42,.70),.032),((-.030,.93,.63),(-.02,1.50,.735),.034),((.045,.93,.60),(.075,1.45,.72),.032),((.110,.93,.62),(.165,1.36,.67),.030),((.01,.93,.54),(.055,1.33,.545),.031)]
def panes(p,fino=True):
    d=None
    for i,(a,b,r) in enumerate(PAN):
        A,B=V(*a),V(*b); L=float(np.linalg.norm(B-A)); e=(B-A)/L; q=p-A; t=np.clip(q@e,0,L); w=q-t[...,None]*e; k=t/L; rr=r*it(k,[0,.08,.22,.80,.93,1.],[.5,.86,1.,1.,.84,.50]); f=V(.25*(i%3-1),.0,1.); f=f-e*(f@e); f/=np.linalg.norm(f); h=np.cross(e,f); x=w@h; y=w@f; zz=w@e; o=np.sqrt(x*x+(y*1.06)**2+zz*zz)-rr
        if fino: s=((t/L)*6.2-x/r*.45)%1-.5; co=ss(.0,.35,y/r)*ss(.05,.12,k)*ss(.97,.9,k); o=o+.007*ss(.16,.04,np.abs(s))*co-.004*ss(.26,.17,np.abs(s))*ss(.10,.17,np.abs(s))*co+.0022*(fbm(p,60,i)-.5)
        d=o if d is None else np.minimum(d,o)
    return d
def pinta_pan(p,n):
    D=[];G=[]
    for i,(a,b,r) in enumerate(PAN): A,B=V(*a),V(*b); L=float(np.linalg.norm(B-A)); e=(B-A)/L; q=p-A; t=np.clip(q@e,0,L); w=q-t[...,None]*e; f=V(.25*(i%3-1),0,1.); f=f-e*(f@e); f/=np.linalg.norm(f); h=np.cross(e,f); x=w@h;y=w@f; D.append(lon(w)-r); s=((t/L)*6.2-x/r*.45)%1-.5; k=t/L; G.append(ss(.17,.08,np.abs(s))*ss(.0,.35,y/r)*ss(.05,.12,k)*ss(.97,.9,k)*1.0+0*k)
    i=np.argmin(np.stack(D),0); gr=np.choose(i,G); c,g=lleno(p,C(196,122,52),.24); a=fbm(p,14,3); c=c*(.70+.55*a)[...,None]; c,g=mezcla(c,g,gr*.9,C(238,206,150),.05); c,g=mezcla(c,g,ss(.62,.72,fbm(p,48,8))*.5,C(240,226,196),.03); pa=ss(1.11,1.10,p[...,1]+.012*np.sin(np.arctan2(p[...,0],p[...,2]-.62)*9)); return mezcla(c,g,pa,C(236,230,214),.06)
def rueda(p,fino=True):
    x=p[...,0]; r=np.sqrt(p[...,1]**2+p[...,2]**2); a=np.arctan2(p[...,2],p[...,1]); d=np.sqrt(x*x+(r-(R-.0125))**2)-.0125; d=u(d,np.maximum(np.abs(x)-.0095,np.abs(r-(R-.030))-.009),.003); bu=np.minimum(np.maximum(np.abs(x)-.048,r-.016),np.maximum(np.abs(np.abs(x)-.030)-.003,r-.028)); return np.minimum(d,bu)
def pinta_rueda(p,n):
    r=np.sqrt(p[...,1]**2+p[...,2]**2); c,g=goma(p,n,2); m=metal(p,n,(196,198,200),.92,3,.2); k=r<R-.0235; c=np.where(k[...,None],m[0],c); g=np.where(k,m[1],g); return mezcla(c,g,(np.abs(p[...,0])>.0085)*(r>R-.0235)*(r<R-.010),C(196,150,92),.12)
# ------------------------------------------------ el abuelo
CAD=(0,1.015,-.225); CAB=(0,1.665,.055); HOI=(.185,1.435,-.035); CODO=(.285,1.215,.125); MUN=(.222,1.075,.345)
abu=Cara(1.,(178,124,96),(214,212,206),calvo=.62,barba=.35,sonrisa=.8,iris=(82,104,116))
BC=base(CAB,(0,-.10,1.),(0,1,.02))
NAV=C(222,218,206)
def camisa(p,fino):
    e=esp(p); d=elip(p,(0,1.115,-.150),(.168,.150,.130)); d=u(d,elip(p,(0,1.13,-.085),(.150,.120,.140)),.05); d=u(d,elip(p,(0,1.325,-.070),(.178,.150,.120)),.07); d=u(d,caps(p,(-.135,1.440,-.055),(.135,1.440,-.055),.062),.07); d=u(d,caps(p,(0,1.47,-.04),(0,1.52,-.02),.068,.062),.03)
    m=u(caps(e,HOI,(.262,1.268,.072),.066,.060),elip(e,(.200,1.425,-.035),(.072,.072,.075)),.03); m=np.maximum(m,-(caps(e,(.262,1.268,.072),(.300,1.18,.14),.050)*1.0)) if False else m; d=u(d,m,.035); d=res(d,caps(p,(0,1.53,.0),(0,1.60,.03),.056),.01); d=y_(d,.985-p[...,1],.02)
    if fino:
        d=d-arrugas(e,HOI,(.262,1.268,.072),(.25,.95),.004,.06,120,2)-caida(p,.006,26,4)*ss(1.42,1.30,p[...,1])-.0045*np.sin(p[...,1]*85+ruido(p,8,3)*8)*ss(1.16,1.04,p[...,1]); d=d-.004*ss(.012,.006,np.abs(p[...,0]+.004*0))*(p[...,2]>-.02)*ss(1.50,1.49,p[...,1]); d=surco(d,np.where(p[...,2]>-.02,np.abs(p[...,0])-.016,9.),.003,.002)
        cu=np.abs(caps(p,(0,1.46,-.035),(0,1.56,.005),.072))-.004
    return d
def cuello(p,fino=True):
    q=loc(p,base((0,1.500,-.010),(0,-.32,1.),(0,1,.35))); r=np.sqrt(q[...,0]**2+(q[...,2]*1.05)**2); d=np.maximum(np.abs(r-.066-.35*np.clip(.022-q[...,1],0,.05))-.004,np.abs(q[...,1]-.004)-.022-.018*ss(.02,.06,q[...,2])*ss(.05,.02,np.abs(q[...,0]))); return res(d,np.maximum(np.abs(q[...,0])-.012-.6*np.clip(.02-q[...,1],0,.06),-q[...,2]),.004)
def pinta_cam(p,n):
    c,g=tela(p,n,NAV,3); 
    for y in(1.44,1.37,1.30,1.23,1.16,1.09): c,g=mezcla(c,g,(np.sqrt(p[...,0]**2+(p[...,1]-y)**2)<.0065)*(p[...,2]>0),C(244,242,236),.4)
    return mezcla(c,g,ss(1.12,1.02,p[...,1])*.12,C(120,100,76))
TIR=[(.078,1.02,.06),(.082,1.20,.09),(.088,1.36,.085),(.092,1.475,.02),(.085,1.500,-.06),(.060,1.40,-.17),(.020,1.27,-.205),(.0,1.20,-.21)]
def tirantes(p,fino):
    e=esp(p); d=camisa(p,False)-.006; x=e[...,0]; y=p[...,1]; de=p[...,2]>-.05; xo=np.where(de,it(y,[1.0,1.2,1.36,1.5],[.078,.082,.088,.090]),it(y,[1.0,1.19,1.22,1.36,1.5],[.045,.012,.012,.050,.088])); return np.maximum(np.maximum(d,-(d+.010)),np.maximum(np.abs(x-xo)-.0165,np.maximum(1.0-y,y-1.60)))
def pinta_tir(p,n): c,g=tela(p,n,C(128,34,30),5); y=p[...,1]; e=np.abs(p[...,0]); c=c*(.8+.25*(np.sin(y*900)>0))[...,None]; h=caja2(e-np.where(p[...,2]>-.05,it(y,[1.0,1.2],[.078,.082]),.03),y-1.11,.020,.012,.004); m=metal(p,n,(196,160,84),.85); k=(np.abs(h)<.004)&(p[...,2]>-.05); return np.where(k[...,None],m[0],c),np.where(k,m[1],g)
def panta(p,fino):
    e=esp(p); d=elip(p,(0,1.0,-.205),(.178,.085,.150)); d=u(d,elip(p,(0,1.03,-.09),(.14,.055,.12)),.05); d=u(d,caps(e,(.085,.985,-.19),(.105,.965,-.08),.088,.082),.05); d=y_(d,p[...,1]-1.045-.02*0,.012)
    if fino: d=d-caida(p,.006,30,6)
    return d
def cinto(p,fino): d=np.minimum(elip(p,(0,1.0,-.205),(.178,.085,.150)),elip(p,(0,1.03,-.09),(.14,.055,.12))); q=camisa(p,False)-.004; return np.maximum(np.maximum(q,-(q+.012)),np.abs(p[...,1]-1.040)-.016)
PAN_=C(74,66,56)
def pinta_pan_(p,n): c,g=tela(p,n,PAN_,8); return c*(.85+.18*(np.sin((p[...,0]+p[...,2]*.3)*520)>0))[...,None],g
def brazo_abu(p,fino):
    e=esp(p); d=caps(e,(.255,1.285,.060),CODO,.043,.038); d=u(d,caps(e,CODO,MUN,.037,.025),.02); d=u(d,elip(e,(CODO[0],CODO[1]-.01,CODO[2]-.02),(.03,.03,.03)),.015); return d
def manos_abu(p,fino): e=esp(p); return agarre(e,(.213,1.012,.385),(-.12,-.2,1.),(.25,1.,-.35),.0165,1.0,-1)
def pinta_piel_abu(p,n): c,g=lleno(p,abu.piel*V(.96,.94,.93),.16); a=fbm(p,14,2); c=c*(.86+.26*a)[...,None]; c,g=mezcla(c,g,ss(.80,.90,ruido(p,110,3))*.4,abu.piel*V(.66,.50,.42)); return mezcla(c,g,ss(.012,.0,np.abs(fbm(p,16,9)-.5))*.18,abu.piel*V(.7,.72,.86))
def bra_todo(p,fino): d=u(brazo_abu(p,fino),manos_abu(p,fino),.012); return d+(.0012*np.sin(p[...,1]*300)*(fbm(p,30,2)-.4) if fino else 0)
def cara_abu(p,fino): return np.minimum(*abu.carne(loc(p,BC),fino))
def pelo_abu(p,fino): return abu.pelos(loc(p,BC),fino)
# sombrero de paja a la espalda, con su cordón
BS=base((0,1.440,-.214),(0,.30,-1.),(0,1,.30))
def sombrero(p,fino=True):
    q=loc(p,BS); x,y,z=q[...,0],q[...,1],q[...,2]; r=np.sqrt(x*x+(y*.94)**2); al=.018*np.cos(np.arctan2(y,x)*2)*ss(.10,.2,r)+.02*ss(.12,.21,r); ala=np.maximum(np.abs(z-al)-.0045,r-.212); c=np.maximum(np.maximum(elip(q,(0,0,.02),(.098,.106,.105)),-z),-elip(q,(0,0,.018),(.091,.099,.098))); c=u(c,ala,.012); d=np.maximum(c,-np.maximum(r-.088,np.abs(z)-.02)); d=u(d,np.where(r<.099,9.,9.),.01)
    if fino: a=np.arctan2(y,x); k=np.where(z>.03,z,r); d=d-.0022*np.abs(np.sin(k*np.pi/.0085))-.0012*np.sin(a*90+np.floor(k/.0085)*np.pi)
    return d
def pinta_som(p,n):
    q=loc(p,BS); x,y,z=q[...,0],q[...,1],q[...,2]; r=np.sqrt(x*x+(y*.94)**2); a=np.arctan2(y,x); k=np.where(z>.03,z,r); c,g=lleno(p,C(222,184,108),.20); c=c*(.68+.22*np.abs(np.sin(k*np.pi/.0085))+.14*np.sin(a*90+np.floor(k/.0085)*np.pi)+.25*(fbm(p,40,2)-.3))[...,None]; return mezcla(c,g,(r>.09)*(z>.024)*(z<.050),C(44,32,30),.12)
def cordon(p,fino): e=esp(p); return cadena(e,[(.095,1.44,-.225,.0038),(.088,1.525,-.09,.0038),(.055,1.505,.045,.0038),(.010,1.440,.078,.0038),(0,1.40,.085,.0055)],.002)
# pierna: muslo (cadera en el origen, cuelga a −y .43) y pierna+zapato (rodilla en el origen, tobillo a −.43)
LM,LP=.415,.415
def muslo(p,fino=True):
    d=cadena(p,[(0,0,0,.082),(0,-.20,.006,.074),(0,-LM,0,.060)],.05)
    if fino: d=d-arrugas(p,(0,0,0),(0,-LM,0),(.05,.95),.006,.08,80,3)-caida(p,.005,30,2)
    return d
def pierna(p,fino=True):
    d=cadena(p,[(0,0,0,.060),(0,-.16,-.012,.060),(0,-LP+.075,-.004,.052)],.04); d=res(d,caps(p,(0,-LP+.06,-.004),(0,-LP-.1,-.004),.046),.006)
    if fino: d=d-arrugas(p,(0,0,0),(0,-LP,0),(.0,.88),.006,.07,85,4)-caida(p,.004,30,5)
    pi=caps(p,(0,-.25,-.004),(0,-LP+.01,-.002),.036,.031); a,b=zapato(p,(0,-LP,0),(0,-.05,1)); return d,pi,a,b
def pinta_pierna(p,n):
    D=np.stack(pierna(p)); i=np.argmin(D,0); a=pinta_pan_(p,n); b=tela(p,n,C(58,62,70),3); b=(b[0]*(.85+.2*(np.sin(p[...,1]*700)>0))[...,None],b[1]); c=tela(p,n,C(108,84,58),4); d=lleno(p,C(190,170,132),.08); cu=(p[...,2]>.045)&(p[...,1]>-LP-.045)&(np.abs(rep(p[...,1],.013))<.003); c=mezcla(c[0],c[1],cu,C(222,212,190)); return np.choose(i[...,None],[q[0] for q in(a,b,c,d)]),np.choose(i,[q[1] for q in(a,b,c,d)])
# ------------------------------------------------ el nieto (6 años): va sentado en el portaequipajes y abraza al abuelo
nin=Cara(.12,(204,152,122),(66,42,28),sonrisa=.75,ojos=1.14,corte=.9,e=.90)
NC=(.045,1.180,-.440); BN=base(NC,(.42,-.02,1.),(.05,1,.0))
def cam_nin(p,fino):
    p=p+V(0,.030,.02)
    d=elip(p,(0,.905,-.475),(.100,.115,.082)); d=u(d,elip(p,(.004,1.000,-.455),(.098,.095,.075)),.05); d=u(d,caps(p,(-.075,1.058,-.445),(.08,1.058,-.44),.036),.04); d=u(d,caps(p,(.02,1.08,-.44),(.03,1.115,-.43),.040),.02)
    for l in(1,-1): d=u(d,caps(p,(l*.088,1.050,-.44),(l*.145,.995,-.375),.040,.042),.025)
    d=res(d,caps(p,(.03,1.10,-.43),(.03,1.2,-.42),.034),.008)
    if fino: d=d-caida(p,.005,34,3)-.003*np.sin(p[...,1]*110+ruido(p,9,2)*8)*ss(.95,.86,p[...,1])
    return d
def pinta_cn(p,n): p=p+V(0,.030,.02); c,g=tela(p,n,C(226,222,212),7); k=np.floor((p[...,1]+.006*fbm(p,8,1))/.022)%2>0; return mezcla(c,g,k,C(44,82,128))
def bra_nin(p,fino):
    d=9.
    for l in(1,-1): q=cadena(p,[(l*.140,.970,-.40,.028),(l*.188,.985,-.275,.026),(l*.176,1.030,-.135,.021)],.015); q=u(q,abierta(p,(l*.176,1.030,-.135),(-l*.50,.10,1.),(-l*1.,0,-.5),.72,l,.9,.10),.012); d=np.minimum(d,q)
    return d
def pierna_nin(p,fino):
    e=esp(p); s=cadena(e,[(.055,.835,-.47,.060),(.115,.795,-.36,.055),(.150,.745,-.285,.050)],.03); s=u(s,elip(p,(0,.835,-.485),(.105,.065,.085)),.03); s=res(s,caps(e,(.150,.745,-.285),(.175,.70,-.22),.043),.005)
    if fino: s=s-caida(p,.004,36,8)
    c=cadena(e,[(.135,.765,-.31,.040),(.168,.700,-.245,.036),(.185,.60,-.265,.033),(.190,.475,-.285,.024)],.015); m=caps(e,(.189,.52,-.278),(.190,.460,-.288),.029,.030); a,b=zapato(e,(.190,.450,-.285),(.18,-.30,1.),e=.70); return s,c,m,a,b
def todo_pn(p,fino): return np.minimum.reduce(pierna_nin(p,fino))
def pinta_pn(p,n):
    D=np.stack(pierna_nin(p,True)); i=np.argmin(D,0); a=tela(p,n,C(150,122,82),3); b=lleno(p,nin.piel,.16); b=(b[0]*(.88+.22*fbm(p,16,2))[...,None],b[1]); b=mezcla(*b,np.exp(-((lon(esp(p)-V(.175,.715,-.205))/.018)**2))*.5,C(170,70,60)); c=tela(p,n,C(236,234,228),5); c=mezcla(*c,np.abs(p[...,1]-.508)<.005,C(180,40,40)); d=tela(p,n,C(176,38,34),6); e=lleno(p,C(238,236,228),.1); L=(a,b,c,d,e); return np.choose(i[...,None],[q[0] for q in L]),np.choose(i,[q[1] for q in L])
def cara_nin(p,fino): return np.minimum(*nin.carne(loc(p,BN),fino))
def pelo_nin(p,fino): return nin.pelos(loc(p,BN),fino)
if __name__=='__main__':
    v=Vehiculo('bici_abuelo',1.45,1280); f0=lambda f:(lambda p:f(p,False))
    v.pon('bici',f0(cuadro),(-.10,.22,-.55),(.10,.92,.44),.0055,2600,pinta_cuadro,cuadro,.8,ao=.03)
    v.pon('bici',f0(sillin),(-.12,.30,-.67),(.12,1.0,-.02),.0055,1500,pinta_sillin,sillin,.8,ao=.04)
    v.pon('bici',f0(cesta),(-.24,.88,.40),(.24,1.17,.76),.0065,1500,pinta_cesta,cesta,.95,ao=.05)
    v.pon('bici',f0(panes),(-.20,1.02,.48),(.22,1.56,.80),.0065,1500,pinta_pan,panes,1.0,ao=.06)
    v.pon('platos',lambda p:platos(p+V(*PED)),(.02,-.11,-.11),(.07,.11,.11),.004,900,lambda p,n:metal(p,n,(186,188,190),.88,2),None,.7,ao=.02)
    for l in(1,-1): v.tubo('platos',[(l*.058,0,0),(l*.066,-l*.165,0)],[.012,.009],CR,.9,6)
    v.tubo('pedal',[(-.045,0,0),(.045,0,0)],.011,(.12,.12,.12),.2,6); v.tubo('pedal',[(-.045,0,.035),(.045,0,.035)],.008,(.12,.12,.12),.2,5); v.tubo('pedal',[(-.045,0,-.035),(.045,0,-.035)],.008,(.12,.12,.12),.2,5)
    # manillar, frenos, cables, timbre, faro, guardabarros de alambre
    v.tubo('bici',curva(MANI,5),.0112,CR,.9,8); v.tubo('bici',[(0,.845,.345),(0,.92,.33),(0,1.04,.40)],.012,CR,.9,8)
    for l in(1,-1):
        v.tubo('bici',curva([(l*.216,1.004,.352),(l*.206,1.019,.415),(l*.185,1.027,.428)],4),.0155,(.10,.09,.09),.12,8); v.tubo('bici',curva([(l*.20,1.02,.44),(l*.215,1.0,.42),(l*.222,.975,.35)],4),.005,CR,.9,6); v.tubo('bici',curva([(l*.20,1.02,.445),(l*.12,1.09,.50),(l*.02,.98,.44),(0,.86,.375)],5),.0028,(.06,.06,.07),.2,5)
    # horquilla
    for l in(1,-1): v.tubo('delante',[(0,.375,-.136),(l*.034,.345,-.13),(l*.040,.16,-.075),(l*.048,.03,-.012),(l*.050,0,0)],[.015,.013,.012,.009,.008],(.10,.27,.28),.46,8)
    for q,z in(('bici',ZT),): v.tubo(q,[(0,R+math.sin(a)*(R+.028),z+math.cos(a)*(R+.028)) for a in np.linspace(.62,3.0,14)],.0085,CR,.9,6)
    v.tubo('delante',[(0,math.sin(a)*(R+.028),math.cos(a)*(R+.028)) for a in np.linspace(.55,2.05,12)],.0085,CR,.9,6)
    # cadena
    v.tubo('bici',[(.045,.275+.09,-.05),(.045,R+.035,ZT)],.0045,(.20,.17,.14),.6,5); v.tubo('bici',[(.045,.275-.09,-.05),(.045,R-.035,ZT)],.0045,(.20,.17,.14),.6,5); v.aro('bici',(.045,R,ZT),(1,0,0),.032,.006,(.3,.28,.26),.7,14,5)
    # rueda con sus 32 radios
    v.pon('rueda',f0(rueda),(-.055,-.35,-.35),(.055,.35,.35),.0065,2400,pinta_rueda,rueda,.55,ao=.02)
    for k in range(28):
        a=math.tau*k/28; b=a+(.55 if k%4<2 else -.55); l=1 if k%2 else -1; v.tubo('rueda',[(l*.030,math.sin(b)*.026,math.cos(b)*.026),(0,math.sin(a)*(R-.036),math.cos(a)*(R-.036))],.0021,CR,.85,3,False)
    # gente
    A=Ropa(); [A.pon(f,q) for f,q in((camisa,pinta_cam),(tirantes,pinta_tir),(panta,pinta_pan_),(cinto,lambda p,n:cuero(p,n,(58,38,26),3)),(bra_todo,pinta_piel_abu))]
    v.pon('abuelo',A.campo(False),(-.40,.90,-.38),(.40,1.60,.46),.0085,6500,A.pinta,A.campo(),.95,ao=.07)
    v.pon('abuelo',f0(cuello),(-.12,1.44,-.13),(.12,1.60,.10),.0045,700,pinta_cam,cuello,1.0,ao=.04)
    for l in(1,-1): v.tubo('abuelo',curva([(l*.095,1.47,-.215),(l*.088,1.535,-.10),(l*.062,1.505,.040),(l*.014,1.44,.088),(0,1.40,.092)],4),.0032,(.36,.22,.12),.2,5)
    v.tubo('abuelo',[(0,1.40,.092),(0,1.36,.090)],[.007,.004],(.36,.22,.12),.2,5)
    B=Ropa(); B.pon(cara_abu,lambda p,n:abu.pinta(loc(p,BC),n@BC[1].T)).pon(pelo_abu,lambda p,n:abu.pinta_pelo(loc(p,BC),n@BC[1].T))
    v.pon('cabeza',lambda p:B.campo(False)(p+V(*CAB)),(-.12,-.185,-.13),(.12,.15,.14),.0046,3600,lambda p,n:B.pinta(p+V(*CAB),n),lambda p:B.campo()(p+V(*CAB)),2.0,ao=.03)
    v.pon('abuelo',f0(sombrero),(-.23,1.17,-.42),(.23,1.61,-.14),.0062,1600,pinta_som,sombrero,.8,ao=.05)
    N=Ropa(); N.pon(cam_nin,pinta_cn).pon(bra_nin,lambda p,n:(lleno(p,nin.piel,.16)[0]*(.88+.22*fbm(p,16,2))[...,None],np.full(len(p),.16,F))).pon(todo_pn,pinta_pn)
    v.pon('nieto',N.campo(False),(-.26,.38,-.60),(.26,1.13,-.0),.0072,4200,N.pinta,N.campo(),.95,ao=.06)
    K=Ropa(); K.pon(cara_nin,lambda p,n:nin.pinta(loc(p,BN),n@BN[1].T)).pon(pelo_nin,lambda p,n:nin.pinta_pelo(loc(p,BN),n@BN[1].T))
    v.pon('carita',lambda p:K.campo(False)(p+V(*NC)),(-.12,-.16,-.13),(.12,.14,.13),.0046,3000,lambda p,n:K.pinta(p+V(*NC),n),lambda p:K.campo()(p+V(*NC)),1.9,ao=.03)
    v.pon('muslo',f0(muslo),(-.10,-.50,-.10),(.10,.10,.10),.008,600,pinta_pan_,muslo,.9,ao=.04)
    v.pon('pierna',lambda p:np.minimum.reduce(pierna(p,False)),(-.08,-.52,-.08),(.08,.08,.20),.0068,1300,pinta_pierna,lambda p:np.minimum.reduce(pierna(p)),.9,ao=.04)
    E=1.45; o=lambda c:(lambda q:q+np.array(c)*E)
    v.guarda(lejos=2200,poses={'platos':o(PED),'pedal':o((.12,.11,-.05)),'cabeza':o(CAB),'carita':o(NC),'rueda':[o((0,R,ZD)),o((0,R,ZT))],'delante':o((0,R,ZD)),'muslo':[o((.095,.985,-.17)),o((-.095,.985,-.17))],'pierna':[o((.10,.60,-.02)),o((-.10,.60,-.02))]})
