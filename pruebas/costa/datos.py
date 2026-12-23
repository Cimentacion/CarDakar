#!/usr/bin/env python3
"""Tablas para la física y la carrera → /tmp/costa/datos.json + .bin"""
import numpy as np, json, os
from perfil import *
D=np.load('/tmp/costa/perfil.npz',allow_pickle=True); J=np.load('/tmp/costa/juego.npz'); G=D['G']; H=D['H']; costa=D['costa']; enp=D['enp']
# límites de cada metro: por la izquierda (mar o barandilla) y por la derecha. 999 = sin barrera
izq=np.full(N,999.);der=np.full(N,-999.); w=zi; p0,p1=M['puente']
izq=np.where(w==4,13.0,izq); der=np.where(w==4,-13.4,der); izq=np.where(w==7,13.2,izq); der=np.where(w==7,-13.4,der); pu=D['PUERTO']>.9; izq=np.where(pu,31.5,izq); der=np.where(pu,-22.,der)
b=(s>p0-25)&(s<p1+25); izq=np.where(b,13.2,izq); der=np.where(b,-13.2,der); der=np.where(w==1,-22.5,der); der=np.where((w==0),-27.,der); der=np.where((w==5)&(OFF<1),-34.,der); der=np.where((w==5)&(OFF>=1),-52.,der); der=np.where(w==6,-58.,der); der=np.where(b,-13.2,der)
izq=np.where((w==5),np.minimum(izq,costa-12),izq); izq=np.where((w==6),np.minimum(izq,costa-13),izq)
# embudos suaves entre un límite y otro (el más estrecho manda, y se abre poco a poco)
def emb(v,mn):
    v=v.copy(); k=12
    for _ in range(3*60):
        a=np.minimum(np.roll(v,1),np.roll(v,-1))+1.4; v=np.minimum(v,np.where(a<mn,a,v))
    return v
izq=emb(izq,75.); der=-emb(-der,75.)
agua=np.where((w<=1)|(w==3)&False,costa+7,999.)          # en las playas se puede entrar en el agua hasta aquí
np.savez('/tmp/costa/limites.npz',izq=izq,der=der,agua=agua)
arr={};pos=0; f=open('/tmp/costa/datos.bin','wb')
def pon(k,a,t):
    global pos
    b=np.asarray(a,{'f':np.float32,'v2':np.float32,'i':np.int32,'b':np.uint8}[t]).tobytes(); f.write(b); arr[k]=[pos,len(b),t]; pos+=len(b)
pon('PT',PT,'v2');pon('TG',TG,'v2');pon('YR',YR,'f');pon('OFF',OFF,'f');pon('CU',CU,'f');pon('H',H,'f');pon('LC',LC,'f');pon('G',G,'f');pon('zi',zi,'b');pon('cer',J['cer'],'i');pon('izq',izq,'f');pon('der',der,'f');pon('costa',np.minimum(costa,agua-7),'f'); pon('agua',agua,'f')
U=np.load('/tmp/costa/duro.npy'); U[:,2]=np.maximum(U[:,2]-.05,.25); pon('duro',U,'f')
OR=np.load('/tmp/costa/orilla.npy'); pon('orilla',np.frombuffer(OR.tobytes(),np.uint8),'b')
f.close(); gz,gx=G.shape
json.dump(dict(arr=arr,num=dict(ow=int(OR.shape[1]),oh=int(OR.shape[0]),N=N,NC=NC,PASO=5.0,mnx=float(D['mn'][0]),mnz=float(D['mn'][1]),PG=10.0,gx=gx,gz=gz,cx=int(J['cx']),cz=int(J['cz']),cel=16.0,Vx=float(D['V'][0]),Vz=float(D['V'][1]),marcas={k:list(v) for k,v in M.items()},zin=[float(q) for q in zin],LAR=LAR)),open('/tmp/costa/datos.json','w')); print('datos',pos//1024,'KB')
