import pickle; from malla import *
d=pickle.load(open('/tmp/abismo/dentro.pkl','rb')); s=[];v=[];l=[]
for b,(a,c) in zip(d['bl'],d['luz']):
    if b[1]=='firme': s.append(b[5][:,0]);v.append((a+c).mean(1));l.append(b[5][:,1])
s=np.concatenate(s);v=np.concatenate(v);l=np.concatenate(l); print(' '.join(f'{x}:{np.median(v[(np.abs(s-x)<20)&(np.abs(l)<12)]):.3f}' for x in range(4340,10800,40)))
