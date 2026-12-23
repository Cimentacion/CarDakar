#!/usr/bin/env python3
"""Junta la geometría, la manda a cuece.c y guarda la luz de cada vértice. cocina.cuece(bloques, nombre, cielo, sol, rayos, rebotes)"""
import numpy as np, subprocess, struct, os
def cuece(bl,nom,cielo,sol,rayos=160,reb=3):
    """bl = lista de (grupo,mat,P,N,A,U,I,E,cap,U2) → (L, S) por bloque"""
    P=np.concatenate([b[2] for b in bl]);NN=np.concatenate([b[3] for b in bl]);A=np.concatenate([b[4] for b in bl]);E=np.concatenate([b[7] for b in bl]); o=np.r_[0,np.cumsum([len(b[2]) for b in bl])]; T=np.concatenate([b[6]+o[i] for i,b in enumerate(bl)]); tapa=np.concatenate([np.full(len(b[6]),b[8] not in(1,3),np.uint8) for b in bl]); calc=np.concatenate([np.full(len(b[2]),(b[8] in(0,3)) and (b[1] not in('luz','haz','nube','vidrio')),np.uint8) for b in bl])
    c=P.mean(0)*0; f=open(f'/tmp/abismo/{nom}_ent.bin','wb'); f.write(struct.pack('3i',len(P),len(T),0)); par=np.zeros(20,np.float32); par[:7]=np.r_[sol[0],sol[1],sol[2]]; par[7:16]=np.r_[cielo[0],cielo[1],cielo[2]]; f.write(par.tobytes())
    for a in(P,NN,A,E): f.write(a.astype(np.float32).tobytes())
    f.write(T.astype(np.int32).tobytes()); f.write(tapa.tobytes()); f.write(calc.tobytes()); f.close()
    subprocess.run(['/tmp/abismo/cuece',f'/tmp/abismo/{nom}_ent.bin',f'/tmp/abismo/{nom}_sal.bin',str(rayos),str(reb)],check=True); r=np.fromfile(f'/tmp/abismo/{nom}_sal.bin',np.float32).reshape(2,-1,3); os.remove(f'/tmp/abismo/{nom}_ent.bin')
    return [(r[0,o[i]:o[i+1]],r[1,o[i]:o[i+1]]) for i in range(len(bl))]
