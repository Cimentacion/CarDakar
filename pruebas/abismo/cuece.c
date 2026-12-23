// Cuece la luz: irradiancia en cada vértice por trazado de rayos (cielo, sol y caras que brillan) con varios rebotes.
// gcc -O3 -march=native -ffast-math -fopenmp cuece.c -o /tmp/abismo/cuece -lm
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <float.h>
typedef struct{float x,y,z;}v3;
static inline v3 V(float x,float y,float z){v3 r={x,y,z};return r;}
static inline v3 add(v3 a,v3 b){return V(a.x+b.x,a.y+b.y,a.z+b.z);} static inline v3 sub(v3 a,v3 b){return V(a.x-b.x,a.y-b.y,a.z-b.z);} static inline v3 mul(v3 a,float k){return V(a.x*k,a.y*k,a.z*k);}
static inline float dot(v3 a,v3 b){return a.x*b.x+a.y*b.y+a.z*b.z;} static inline v3 cross(v3 a,v3 b){return V(a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x);} static inline v3 norm(v3 a){return mul(a,1.f/sqrtf(dot(a,a)+1e-20f));}
int nv,nt,ns; v3*P,*NN,*A,*E;int*T;unsigned char*tapa;v3*L;           // L = irradiancia acumulada
typedef struct{float mn[3],mx[3];int izq,n;}Nodo; Nodo*B;int nb=0;int*ord;v3*cen;v3*tmn,*tmx; v3*e1,*e2,*o0;
static void cal(int n,int a,int b){Nodo*q=B+n;for(int k=0;k<3;k++){q->mn[k]=FLT_MAX;q->mx[k]=-FLT_MAX;}for(int i=a;i<b;i++){float*m=(float*)&tmn[ord[i]],*x=(float*)&tmx[ord[i]];for(int k=0;k<3;k++){if(m[k]<q->mn[k])q->mn[k]=m[k];if(x[k]>q->mx[k])q->mx[k]=x[k];}}}
static void parte(int n,int a,int b){cal(n,a,b);Nodo*q=B+n;q->izq=a;q->n=b-a;if(b-a<=3)return;
 float cm[3]={FLT_MAX,FLT_MAX,FLT_MAX},cx[3]={-FLT_MAX,-FLT_MAX,-FLT_MAX};for(int i=a;i<b;i++){float*c=(float*)&cen[ord[i]];for(int k=0;k<3;k++){if(c[k]<cm[k])cm[k]=c[k];if(c[k]>cx[k])cx[k]=c[k];}}
 float mejor=FLT_MAX;int ej=-1;float cor=0; const int K=16;
 for(int k=0;k<3;k++){if(cx[k]-cm[k]<1e-5f)continue;float bmn[16][3],bmx[16][3];int bc[16]={0};for(int j=0;j<K;j++)for(int d=0;d<3;d++){bmn[j][d]=FLT_MAX;bmx[j][d]=-FLT_MAX;}
  float es=K/(cx[k]-cm[k]);for(int i=a;i<b;i++){int t=ord[i];int j=(int)((((float*)&cen[t])[k]-cm[k])*es);if(j>=K)j=K-1;bc[j]++;float*m=(float*)&tmn[t],*x=(float*)&tmx[t];for(int d=0;d<3;d++){if(m[d]<bmn[j][d])bmn[j][d]=m[d];if(x[d]>bmx[j][d])bmx[j][d]=x[d];}}
  float la[16],ra[16];int lc[16],rc[16];float m[3]={FLT_MAX,FLT_MAX,FLT_MAX},x[3]={-FLT_MAX,-FLT_MAX,-FLT_MAX};int c=0;for(int j=0;j<K;j++){for(int d=0;d<3;d++){if(bmn[j][d]<m[d])m[d]=bmn[j][d];if(bmx[j][d]>x[d])x[d]=bmx[j][d];}c+=bc[j];float X=x[0]-m[0],Y=x[1]-m[1],Z=x[2]-m[2];la[j]=c?X*Y+Y*Z+Z*X:0;lc[j]=c;}
  for(int d=0;d<3;d++){m[d]=FLT_MAX;x[d]=-FLT_MAX;}c=0;for(int j=K-1;j>=0;j--){for(int d=0;d<3;d++){if(bmn[j][d]<m[d])m[d]=bmn[j][d];if(bmx[j][d]>x[d])x[d]=bmx[j][d];}c+=bc[j];float X=x[0]-m[0],Y=x[1]-m[1],Z=x[2]-m[2];ra[j]=c?X*Y+Y*Z+Z*X:0;rc[j]=c;}
  for(int j=0;j<K-1;j++){float co=la[j]*lc[j]+ra[j+1]*rc[j+1];if(lc[j]&&rc[j+1]&&co<mejor){mejor=co;ej=k;cor=cm[k]+(j+1)/es;}}}
 if(ej<0)return;int i=a,j=b-1;while(i<=j){if(((float*)&cen[ord[i]])[ej]<cor)i++;else{int t=ord[i];ord[i]=ord[j];ord[j]=t;j--;}}
 if(i==a||i==b)return;int h=nb;nb+=2;q->izq=h;q->n=-1;parte(h,a,i);parte(h+1,i,b);}
static inline int corta(v3 o,v3 d,float tmax,float*th,float*uh,float*vh,int*id,int sombra){float ix=1.f/(fabsf(d.x)<1e-9f?1e-9f:d.x),iy=1.f/(fabsf(d.y)<1e-9f?1e-9f:d.y),iz=1.f/(fabsf(d.z)<1e-9f?1e-9f:d.z);int pila[64],sp=0;pila[sp++]=0;float best=tmax;int hay=0;
 while(sp){Nodo*q=B+pila[--sp];float t1=(q->mn[0]-o.x)*ix,t2=(q->mx[0]-o.x)*ix,a=fminf(t1,t2),b=fmaxf(t1,t2);t1=(q->mn[1]-o.y)*iy;t2=(q->mx[1]-o.y)*iy;a=fmaxf(a,fminf(t1,t2));b=fminf(b,fmaxf(t1,t2));t1=(q->mn[2]-o.z)*iz;t2=(q->mx[2]-o.z)*iz;a=fmaxf(a,fminf(t1,t2));b=fminf(b,fmaxf(t1,t2));
  if(b<fmaxf(a,0.f)||a>best)continue; if(q->n<0){Nodo*i=B+q->izq;v3 ci=V(i->mn[0]+i->mx[0],i->mn[1]+i->mx[1],i->mn[2]+i->mx[2]),cj=V(i[1].mn[0]+i[1].mx[0],i[1].mn[1]+i[1].mx[1],i[1].mn[2]+i[1].mx[2]);if(dot(sub(ci,cj),d)<0){pila[sp++]=q->izq+1;pila[sp++]=q->izq;}else{pila[sp++]=q->izq;pila[sp++]=q->izq+1;}continue;}
  for(int k=0;k<q->n;k++){int t=ord[q->izq+k];v3 h=cross(d,e2[t]);float det=dot(e1[t],h);if(fabsf(det)<1e-10f)continue;float f=1.f/det;v3 s=sub(o,o0[t]);float u=f*dot(s,h);if(u<0||u>1)continue;v3 r=cross(s,e1[t]);float v=f*dot(d,r);if(v<0||u+v>1)continue;float w=f*dot(e2[t],r);if(w>1e-3f&&w<best){best=w;hay=1;*id=t;*uh=u;*vh=v;if(sombra)return 1;}}}
 *th=best;return hay;}
static v3 cielo(v3 d,const float*c){float h=d.y;if(h<0)return V(c[6],c[7],c[8]);float k=powf(1.f-h,3.f);return V(c[0]+(c[3]-c[0])*k,c[1]+(c[4]-c[1])*k,c[2]+(c[5]-c[2])*k);}
static inline unsigned rn(unsigned*s){*s^=*s<<13;*s^=*s>>17;*s^=*s<<5;return*s;} static inline float rf(unsigned*s){return(rn(s)>>8)*(1.f/16777216.f);}
int main(int c,char**v){FILE*f=fopen(v[1],"rb");int rayos=atoi(v[3]),reb=atoi(v[4]);int cab[3];fread(cab,4,3,f);nv=cab[0];nt=cab[1];float par[20];fread(par,4,20,f);        // sol dir(3) col(3) radio(1) cielo cenit(3) horizonte(3) abajo(3)
 P=malloc(nv*12);NN=malloc(nv*12);A=malloc(nv*12);E=malloc(nv*12);T=malloc(nt*12);tapa=malloc(nt);unsigned char*calc=malloc(nv);fread(P,12,nv,f);fread(NN,12,nv,f);fread(A,12,nv,f);fread(E,12,nv,f);fread(T,12,nt,f);fread(tapa,1,nt,f);fread(calc,1,nv,f);fclose(f);
 int m=0;ord=malloc(nt*4);cen=malloc(nt*12);tmn=malloc(nt*12);tmx=malloc(nt*12);e1=malloc(nt*12);e2=malloc(nt*12);o0=malloc(nt*12);
 v3*Q=calloc(nv,12);int*cu=calloc(nv,4);
 for(int t=0;t<nt;t++){v3 a=P[T[3*t]],b=P[T[3*t+1]],d=P[T[3*t+2]];o0[t]=a;e1[t]=sub(b,a);e2[t]=sub(d,a);tmn[t]=V(fminf(a.x,fminf(b.x,d.x)),fminf(a.y,fminf(b.y,d.y)),fminf(a.z,fminf(b.z,d.z)));tmx[t]=V(fmaxf(a.x,fmaxf(b.x,d.x)),fmaxf(a.y,fmaxf(b.y,d.y)),fmaxf(a.z,fmaxf(b.z,d.z)));cen[t]=mul(add(add(a,b),d),1/3.f);if(tapa[t])ord[m++]=t;for(int k=0;k<3;k++){Q[T[3*t+k]]=add(Q[T[3*t+k]],cen[t]);cu[T[3*t+k]]++;}}
 B=malloc(sizeof(Nodo)*(2*m+8));nb=1;parte(0,0,m);fprintf(stderr,"bvh %d nodos, %d tri, %d vert\n",nb,m,nv);
 v3*D=calloc(nv,12),*S=calloc(nv,12);L=calloc(nv,12);v3 sd=norm(V(par[0],par[1],par[2])),sc=V(par[3],par[4],par[5]);
 // punto de medida: un poco hacia dentro de sus caras y despegado
 #pragma omp parallel for schedule(dynamic,256)
 for(int i=0;i<nv;i++){v3 q=cu[i]?mul(Q[i],1.f/cu[i]):P[i];v3 r=sub(q,P[i]);float l=sqrtf(dot(r,r))+1e-6f;float k=fminf(.18f,.35f/l);Q[i]=add(add(P[i],mul(r,k)),mul(NN[i],.06f));}
 #pragma omp parallel for schedule(dynamic,128)
 for(int i=0;i<nv;i++){if(!calc[i])continue;float nl=dot(NN[i],sd);if(nl<=0)continue;unsigned s=i*2654435761u+7;int R=16,oc=0;for(int k=0;k<R;k++){v3 d=norm(V(sd.x+par[6]*(rf(&s)-.5f),sd.y+par[6]*(rf(&s)-.5f),sd.z+par[6]*(rf(&s)-.5f)));float t,u,w;int id;oc+=!corta(Q[i],d,1e9f,&t,&u,&w,&id,1);}S[i]=mul(sc,nl*oc/(float)R);}
 // luz directa de las caras que brillan: se reparten las muestras según lo que cada una puede dar a ese punto
 int nl=0;int*lt=malloc(nt*4);for(int t=0;t<nt;t++){v3 e=add(add(E[T[3*t]],E[T[3*t+1]]),E[T[3*t+2]]);if(tapa[t]&&e.x+e.y+e.z>1e-4f)lt[nl++]=t;}
 v3*lc=malloc((nl+1)*12),*ln=malloc((nl+1)*12),*le=malloc((nl+1)*12);float*la=malloc((nl+1)*4),*lp=malloc((nl+1)*4);
 for(int i=0;i<nl;i++){int t=lt[i];v3 g=cross(e1[t],e2[t]);float a=.5f*sqrtf(dot(g,g));ln[i]=norm(g);if(dot(ln[i],NN[T[3*t]])<0)ln[i]=mul(ln[i],-1);lc[i]=cen[t];la[i]=a;le[i]=mul(add(add(E[T[3*t]],E[T[3*t+1]]),E[T[3*t+2]]),1/3.f);lp[i]=a*(le[i].x+le[i].y+le[i].z);}
 v3*D0=calloc(nv,12);int NL=rayos/2<64?64:rayos/2;fprintf(stderr,"%d caras de luz\n",nl);
 #pragma omp parallel
 {float*w=malloc((nl+1)*4);
 #pragma omp for schedule(dynamic,128)
 for(int i=0;i<nv;i++){if(!calc[i]||!nl)continue;v3 p=Q[i],n=NN[i];float tot=0;for(int j=0;j<nl;j++){v3 d=sub(lc[j],p);float d2=dot(d,d)+la[j]*.3f,c1=dot(d,n),c2=-dot(d,ln[j]);float r=sqrtf(la[j]);c1=c1+r>0?fmaxf(c1,.15f*r):0;c2=c2>0?c2:0;float k=lp[j]*c1*c2/(d2*d2);w[j]=k;tot+=k;}
  if(tot<=0)continue;unsigned s=i*2654435761u+99;rf(&s);float paso=tot/NL,u=rf(&s)*paso,ac=0;int j=0;v3 su=V(0,0,0);
  for(int k=0;k<NL;k++){float x=u+k*paso;while(j<nl-1&&ac+w[j]<x){ac+=w[j];j++;}if(w[j]<=0)continue;float a=rf(&s),b=rf(&s);if(a+b>1){a=1-a;b=1-b;}int t=lt[j];v3 q=add(o0[t],add(mul(e1[t],a),mul(e2[t],b))),d=sub(q,p);float d2=dot(d,d),dd=sqrtf(d2);d=mul(d,1/dd);float c1=dot(d,n),c2=-dot(d,ln[j]);if(c1<=0||c2<=0)continue;float t_,uu,vv;int id;if(corta(p,d,dd-.08f,&t_,&uu,&vv,&id,1))continue;
   float g=c1*c2/(d2+.05f)*la[j]/3.14159265f*(tot/w[j])/NL;su=add(su,mul(le[j],g));}
  D0[i]=su;}
 free(w);}
 memcpy(L,D0,nv*12);
 for(int r=0;r<reb;r++){
  #pragma omp parallel for schedule(dynamic,128)
  for(int i=0;i<nv;i++){if(!calc[i])continue;unsigned s=(i*2654435761u)^(r*40503u+11);v3 n=NN[i],a=fabsf(n.y)<.9f?V(0,1,0):V(1,0,0),tx=norm(cross(a,n)),ty=cross(n,tx);v3 sum=V(0,0,0);float o1=rf(&s),o2=rf(&s);
   for(int k=0;k<rayos;k++){float u1=fmodf((k+.5f)/rayos+o1,1.f),u2=fmodf(k*.61803398875f+o2,1.f);float ra=sqrtf(u1),ph=6.2831853f*u2;v3 d=add(add(mul(tx,ra*cosf(ph)),mul(ty,ra*sinf(ph))),mul(n,sqrtf(1.f-u1)));float t,u,w;int id;
    if(!corta(Q[i],d,1e9f,&t,&u,&w,&id,0)){sum=add(sum,cielo(d,par+7));continue;}
    int*q=T+3*id;v3 gn=cross(e1[id],e2[id]);if(dot(gn,d)*dot(gn,NN[q[0]])>0)continue;      // por detrás: negro
    float z=1-u-w;v3 em=add(add(mul(E[q[0]],z),mul(E[q[1]],u)),mul(E[q[2]],w));
    v3 li=V(0,0,0);for(int j=0;j<3;j++){float k2=j==0?z:(j==1?u:w);v3 ir=add(L[q[j]],S[q[j]]),al=A[q[j]];li=add(li,mul(V(ir.x*al.x,ir.y*al.y,ir.z*al.z),k2));}
    (void)em;sum=add(sum,li);}
   D[i]=add(D0[i],mul(sum,1.f/rayos));}
  memcpy(L,D,nv*12);fprintf(stderr,"rebote %d\n",r+1);}
 f=fopen(v[2],"wb");fwrite(L,12,nv,f);fwrite(S,12,nv,f);fclose(f);return 0;}
