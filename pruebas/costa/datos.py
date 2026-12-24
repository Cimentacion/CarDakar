#!/usr/bin/env python3
"""Tablas para la física y la carrera → /tmp/costa/datos.json + .bin"""
import numpy as np, json, os
from perfil import *
D=np.load('/tmp/costa/perfil.npz',allow_pickle=True); J=np.load('/tmp/costa/juego.npz'); G=D['G']; H=D['H']; costa=D['costa']; enp=D['enp']
# límites de cada metro: por la izquierda (mar o barandilla) y por la derecha. 999 = sin barrera
L_=np.load('/tmp/costa/limites.npz'); izq,der,agua,fijo=[L_[k] for k in('izq','der','agua','fijo')]          # las hace datos_lim.py
# el suelo llega hasta la barrera: si no, un coche estrecho (la bici) pisa la pendiente que hay entre la columna de 12 m y la de 14 y se cuela
H=H.copy(); pm=int(np.argmin(np.abs(LC-14.))); nm=int(np.argmin(np.abs(LC+14.)))
for c,d,lim in((pm,pm-1,izq),(nm,nm+1,-der)): m=lim<14.; H[m,c]=np.maximum(H[m,c],H[m,d])
arr={};pos=0; f=open('/tmp/costa/datos.bin','wb')
def pon(k,a,t):
    global pos
    b=np.asarray(a,{'f':np.float32,'v2':np.float32,'i':np.int32,'b':np.uint8}[t]).tobytes(); f.write(b); arr[k]=[pos,len(b),t]; pos+=len(b)
pon('PT',PT,'v2');pon('TG',TG,'v2');pon('YR',YR,'f');pon('OFF',OFF,'f');pon('CU',CU,'f');pon('H',H,'f');pon('LC',LC,'f');pon('G',G,'f');pon('zi',zi,'b');pon('cer',J['cer'],'i');pon('izq',izq,'f');pon('der',der,'f');pon('costa',np.minimum(costa,agua-7),'f'); pon('agua',agua,'f')
U=np.load('/tmp/costa/duro.npy'); U[:,2]=np.maximum(U[:,2]-.05,.25); pon('duro',U,'f')
OR=np.load('/tmp/costa/orilla.npy').astype(np.float32)
# junto al puente el agua creía que era tierra y lo pintaba todo de espuma
from scipy.ndimage import distance_transform_edt as _edt; from scipy.spatial import cKDTree as _kd
_x,_z=np.meshgrid(float(D['mn'][0])+(np.arange(OR.shape[1])+.5)*5,float(D['mn'][1])+(np.arange(OR.shape[0])+.5)*5); _q=np.stack([_x.ravel(),_z.ravel()],1); _d,_j=_kd(PT).query(_q,distance_upper_bound=150); _k=np.isfinite(_d); _j=np.where(_k,_j,0); _l=((_q-PT[_j])*IZ[_j]).sum(1); _k&=(s[_j]>M['puente'][0]-190)&(s[_j]<M['puente'][1]+210)&(np.abs(_l)<104); _h=np.full(len(_q),9.); _i=np.flatnonzero(_k); _c=np.clip(np.searchsorted(LC,_l[_i])-1,0,NC-2); _t=(_l[_i]-LC[_c])/(LC[_c+1]-LC[_c]); _H0=D['H']; _h[_i]=_H0[_j[_i],_c]*(1-_t)+_H0[_j[_i],_c+1]*_t; _ag=(_h<-.2).reshape(OR.shape); _agua=(OR>0)|_ag; OR=np.where(_ag&(OR<12),np.maximum(OR,_edt(_agua)*5-2.),OR); print('agua corregida',int(_ag.sum())); OR=OR.astype(np.float16); pon('orilla',np.frombuffer(OR.tobytes(),np.uint8),'b')
f.close(); gz,gx=G.shape
json.dump(dict(arr=arr,num=dict(ow=int(OR.shape[1]),oh=int(OR.shape[0]),N=N,NC=NC,PASO=5.0,mnx=float(D['mn'][0]),mnz=float(D['mn'][1]),PG=10.0,gx=gx,gz=gz,cx=int(J['cx']),cz=int(J['cz']),cel=16.0,Vx=float(D['V'][0]),Vz=float(D['V'][1]),marcas={k:list(v) for k,v in M.items()},zin=[float(q) for q in zin],LAR=LAR)),open('/tmp/costa/datos.json','w')); print('datos',pos//1024,'KB')
