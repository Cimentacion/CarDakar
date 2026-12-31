// Luz cocida de los edificios: hueco de cielo, sol y bombillas. gcc -O3 -march=native -ffast-math -fopenmp -shared -fPIC
#include <math.h>
#include <stdlib.h>
#include <string.h>
typedef struct{float lo[3],hi[3];int izq,n;}Nodo;
static Nodo*N;static int nn;static int*ix;static const float*T;static float*ce;
static void caja(int a,int n,Nodo*q){for(int k=0;k<3;k++){q->lo[k]=1e9f;q->hi[k]=-1e9f;}for(int i=a;i<a+n;i++){const float*t=T+9*ix[i];for(int v=0;v<3;v++)for(int k=0;k<3;k++){float c=t[v*3+k];if(c<q->lo[k])q->lo[k]=c;if(c>q->hi[k])q->hi[k]=c;}}}
static int eje;static int cmp(const void*a,const void*b){float x=ce[3**(int*)a+eje],y=ce[3**(int*)b+eje];return x<y?-1:x>y;}
static void parte(int q,int a,int n){caja(a,n,N+q);if(n<=4){N[q].izq=a;N[q].n=n;return;}
 float m[3];for(int k=0;k<3;k++)m[k]=N[q].hi[k]-N[q].lo[k];eje=m[0]>m[1]?(m[0]>m[2]?0:2):(m[1]>m[2]?1:2);qsort(ix+a,n,sizeof(int),cmp);
 int h=n/2;int l=nn;nn+=2;N[q].izq=l;N[q].n=0;parte(l,a,h);parte(l+1,a+h,n-h);}
void prepara(const float*t,int m){T=t;free(N);free(ix);free(ce);N=malloc(sizeof(Nodo)*(2*m+4));ix=malloc(sizeof(int)*m);ce=malloc(sizeof(float)*3*m);
 for(int i=0;i<m;i++){ix[i]=i;for(int k=0;k<3;k++)ce[i*3+k]=(t[i*9+k]+t[i*9+3+k]+t[i*9+6+k])/3;}nn=1;parte(0,0,m);}
static int choca(const float*o,const float*d,float lim){float id[3]={1/(fabsf(d[0])<1e-7f?1e-7f:d[0]),1/(fabsf(d[1])<1e-7f?1e-7f:d[1]),1/(fabsf(d[2])<1e-7f?1e-7f:d[2])};
 int p[64],s=0;p[s++]=0;while(s){Nodo*q=N+p[--s];float a=0,b=lim;for(int k=0;k<3;k++){float u=(q->lo[k]-o[k])*id[k],v=(q->hi[k]-o[k])*id[k];if(u>v){float w=u;u=v;v=w;}if(u>a)a=u;if(v<b)b=v;}
  if(a>b)continue;if(!q->n){p[s++]=q->izq;p[s++]=q->izq+1;continue;}
  for(int i=q->izq;i<q->izq+q->n;i++){const float*t=T+9*ix[i];float e1[3],e2[3],h[3],w[3],c[3];for(int k=0;k<3;k++){e1[k]=t[3+k]-t[k];e2[k]=t[6+k]-t[k];w[k]=o[k]-t[k];}
   h[0]=d[1]*e2[2]-d[2]*e2[1];h[1]=d[2]*e2[0]-d[0]*e2[2];h[2]=d[0]*e2[1]-d[1]*e2[0];float D=e1[0]*h[0]+e1[1]*h[1]+e1[2]*h[2];if(fabsf(D)<1e-9f)continue;float f=1/D,u=f*(w[0]*h[0]+w[1]*h[1]+w[2]*h[2]);if(u<0||u>1)continue;
   c[0]=w[1]*e1[2]-w[2]*e1[1];c[1]=w[2]*e1[0]-w[0]*e1[2];c[2]=w[0]*e1[1]-w[1]*e1[0];float v=f*(d[0]*c[0]+d[1]*c[1]+d[2]*c[2]);if(v<0||u+v>1)continue;float r=f*(e2[0]*c[0]+e2[1]*c[1]+e2[2]*c[2]);if(r>1e-3f&&r<lim)return 1;}}
 return 0;}
static float vdc(unsigned b){b=(b<<16)|(b>>16);b=((b&0x55555555u)<<1)|((b&0xAAAAAAAAu)>>1);b=((b&0x33333333u)<<2)|((b&0xCCCCCCCCu)>>2);b=((b&0x0F0F0F0Fu)<<4)|((b&0xF0F0F0F0u)>>4);b=((b&0x00FF00FFu)<<8)|((b&0xFF00FF00u)>>8);return b*2.3283064e-10f;}
// cielo que ve cada vértice (suelo en y=suelo: devuelve algo de luz)
void cielo(const float*P,const float*n,int m,int ra,float lim,float suelo,float bote,float*o){
#pragma omp parallel for schedule(dynamic,64)
 for(int i=0;i<m;i++){const float*q=n+3*i;float a[3],b[3];if(fabsf(q[1])<.9f){a[0]=q[2];a[1]=0;a[2]=-q[0];}else{a[0]=0;a[1]=-q[2];a[2]=q[1];}float l=1/sqrtf(a[0]*a[0]+a[1]*a[1]+a[2]*a[2]);for(int k=0;k<3;k++)a[k]*=l;
  b[0]=q[1]*a[2]-q[2]*a[1];b[1]=q[2]*a[0]-q[0]*a[2];b[2]=q[0]*a[1]-q[1]*a[0];float s=0;
  for(int r=0;r<ra;r++){float u=(r+.5f)/ra,f=6.2831853f*vdc(r)+i*2.399963f,z=sqrtf(1-u),w=sqrtf(u),d[3],p[3];for(int k=0;k<3;k++){d[k]=a[k]*w*cosf(f)+b[k]*w*sinf(f)+q[k]*z;p[k]=P[3*i+k]+q[k]*.02f;}
   float t=lim;int ab=0;if(d[1]<-1e-4f){float g=(p[1]-suelo)/-d[1];if(g<t){t=g;ab=1;}}
   if(!choca(p,d,t))s+=ab?bote:1;}o[i]=s/ra;}}
void sol(const float*P,const float*n,int m,const float*S,float blando,int ra,float lim,float*o){
 float a[3]={S[2],0,-S[0]},l=1/sqrtf(a[0]*a[0]+a[2]*a[2]+1e-9f);a[0]*=l;a[2]*=l;float b[3]={S[1]*a[2],S[2]*a[0]-S[0]*a[2],-S[1]*a[0]};
#pragma omp parallel for schedule(dynamic,64)
 for(int i=0;i<m;i++){float s=0;if(n[3*i]*S[0]+n[3*i+1]*S[1]+n[3*i+2]*S[2]<-.05f){o[i]=0;continue;}for(int r=0;r<ra;r++){float u=sqrtf((r+.5f)/ra)*blando,f=2.399963f*r+i,d[3],p[3];for(int k=0;k<3;k++){d[k]=S[k]+a[k]*u*cosf(f)+b[k]*u*sinf(f);p[k]=P[3*i+k]+n[3*i+k]*.03f;}
   if(!choca(p,d,lim))s+=1;}o[i]=s/ra;}}
void lampara(const float*P,const float*n,int m,const float*L,int nl,float*o){
#pragma omp parallel for schedule(dynamic,64)
 for(int i=0;i<m;i++){float s=0;for(int j=0;j<nl;j++){const float*g=L+4*j;float d[3],p[3],r=0,c=0;for(int k=0;k<3;k++){p[k]=P[3*i+k]+n[3*i+k]*.03f;d[k]=g[k]-p[k];r+=d[k]*d[k];}r=sqrtf(r);if(r>22)continue;for(int k=0;k<3;k++){d[k]/=r;c+=d[k]*n[3*i+k];}c=c*.75f+.25f;if(c<=0)continue;if(!choca(p,d,r-.12f))s+=g[3]*c/(1+r*r*.16f);}o[i]=s;}}
