import sys,time; from casas import *
for n in (sys.argv[1:] or TODAS):
    t=time.time(); k=TODAS[n](); k.cierra(48); P,N,C,U,M,T,ao=k.m
    print("%-13s v %5d t %5d choques %3d botín %d serv %s notas %d luces %d  caja %s %s  %.1fs"%(n,len(P),len(T),len(k.cajas),len(k.botin),[s[0] for s in k.serv],len(k.notas),len(k.luces),P.min(0).round(1),P.max(0).round(1),time.time()-t))
