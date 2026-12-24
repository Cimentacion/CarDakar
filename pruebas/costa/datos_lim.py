#!/usr/bin/env python3
"""Barreras de cada metro de la isla → /tmp/costa/limites.npz"""
import numpy as np, json, os
from perfil import *
D=np.load('/tmp/costa/perfil.npz',allow_pickle=True); J=np.load('/tmp/costa/juego.npz'); G=D['G']; H=D['H']; costa=D['costa']; enp=D['enp']
# límites de cada metro: por la izquierda (mar o barandilla) y por la derecha. 999 = sin barrera
izq=np.full(N,999.);der=np.full(N,-999.); w=zi; p0,p1=M['puente']
izq=np.where(w==4,13.0,izq); der=np.where(w==4,-13.4,der); izq=np.where(w==7,13.2,izq); der=np.where(w==7,-13.4,der); pu=D['PUERTO']>.9; izq=np.where(pu,31.5,izq); der=np.where(pu,-22.,der)
b=(s>p0-25)&(s<p1+25); izq=np.where(b,13.2,izq); der=np.where(b,-13.2,der); der=np.where(w==1,-22.5,der); der=np.where((w==0),-27.,der); der=np.where((w==5)&(OFF<1),-34.,der); der=np.where((w==5)&(OFF>=1),-52.,der); der=np.where(w==6,-58.,der); der=np.where(b,-13.2,der)
# el puente y sus dos rampas: la barandilla sigue pegada a la calzada hasta que hay tierra firme a los lados
FIJO=(p0-150,p1+170); fijo=(s>=FIJO[0])&(s<=FIJO[1]); izq=np.where(fijo,13.2,izq); der=np.where(fijo,-13.2,der); suelta_i=(s>=FIJO[0]-260)&(s<FIJO[0])|(s>FIJO[1])&(s<FIJO[1]+260); suelta_d=(s>FIJO[1])&(s<FIJO[1]+260)          # aquí se abre deprisa y no se dibuja nada
izq=np.where((w==5),np.minimum(izq,costa-12),izq); izq=np.where((w==6),np.minimum(izq,costa-13),izq)
# embudos suaves entre un límite y otro (el más estrecho manda, y se abre poco a poco)
def emb(v,mn,su):
    v=v.copy(); k=12
    for _ in range(3*60):
        a=np.minimum(np.roll(v,1),np.roll(v,-1))+np.where(su,6.,1.4); v=np.minimum(v,np.where(a<mn,a,v))
    return v
izq=emb(izq,75.,suelta_i); der=-emb(-der,75.,suelta_d); dib_i=(izq<74)&~suelta_i; dib_d=(der>-74)&~suelta_d
agua=np.where((w<=1)|(w==3)&False,costa+7,999.)          # en las playas se puede entrar en el agua hasta aquí
np.savez('/tmp/costa/limites.npz',izq=izq,der=der,agua=agua,fijo=fijo,dib_i=dib_i,dib_d=dib_d)
