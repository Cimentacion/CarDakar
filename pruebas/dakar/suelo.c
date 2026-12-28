// Cuentas gordas del relieve de DAKAR PURO: ruido, avalanchas de arena, erosión por agua, sombra del sol y luz de cielo.
// gcc -O3 -march=native -ffast-math -fopenmp -shared -fPIC suelo.c -o /tmp/dk/suelo.so -lm
#include <math.h>
#include <stdlib.h>
#include <string.h>
#define I(x,z) ((size_t)(z)*nx+(x))
static inline float lerp(float a,float b,float t){return a+(b-a)*t;}
static inline unsigned h2(int x,int z,unsigned s){unsigned h=(unsigned)x*374761393u+(unsigned)z*668265263u+s*2246822519u;h=(h^(h>>13))*1274126177u;h^=h>>16;h*=2654435761u;return h^(h>>15);}
static const float GX[16]={1,0.924f,0.707f,0.383f,0,-0.383f,-0.707f,-0.924f,-1,-0.924f,-0.707f,-0.383f,0,0.383f,0.707f,0.924f};
static const float GZ[16]={0,0.383f,0.707f,0.924f,1,0.924f,0.707f,0.383f,0,-0.383f,-0.707f,-0.924f,-1,-0.924f,-0.707f,-0.383f};
static inline float gr(int x,int z,unsigned s,float fx,float fz){unsigned k=h2(x,z,s)&15;return GX[k]*fx+GZ[k]*fz;}
static float per(float x,float z,unsigned s){
	int ix=(int)floorf(x),iz=(int)floorf(z);float fx=x-ix,fz=z-iz;
	float u=fx*fx*fx*(fx*(fx*6-15)+10),v=fz*fz*fz*(fz*(fz*6-15)+10);
	return 1.52f*lerp(lerp(gr(ix,iz,s,fx,fz),gr(ix+1,iz,s,fx-1,fz),u),lerp(gr(ix,iz+1,s,fx,fz-1),gr(ix+1,iz+1,s,fx-1,fz-1),u),v);
}
// modo 0 = fbm (−1..1), 1 = crestas afiladas (0..1), 2 = borreguitos (0..1)
void ruido(const float*px,const float*pz,float*o,long n,float f,int oc,float ga,unsigned s,int modo){
	#pragma omp parallel for schedule(static)
	for(long i=0;i<n;i++){
		float x=px[i]*f+17.3f,z=pz[i]*f-9.1f,a=1,t=0,m=0,pes=1;
		for(int k=0;k<oc;k++){
			float v=per(x,z,s+k*101u);
			if(modo==0)t+=a*v;
			else if(modo==1){v=1-fabsf(v);v*=v;v*=pes;pes=v*1.6f;if(pes>1)pes=1;t+=a*v;}
			else t+=a*fabsf(v);
			m+=a;a*=ga;
			float x2=x*1.62f+z*1.18f+3.7f;z=z*1.62f-x*1.18f+1.9f;x=x2;
		}
		o[i]=t/m;
	}
}
// La arena no se tiene a más de su ángulo: se desliza cuesta abajo
void relaja(float*h,int nx,int nz,float g,float tg,int vueltas,const float*mas){
	float*d=calloc((size_t)nx*nz,4);
	static const int DX[8]={1,-1,0,0,1,1,-1,-1},DZ[8]={0,0,1,-1,1,-1,1,-1};
	for(int v=0;v<vueltas;v++){
		memset(d,0,(size_t)nx*nz*4);
		for(int z=1;z<nz-1;z++)for(int x=1;x<nx-1;x++){
			size_t i=I(x,z);if(mas&&mas[i]<0.02f)continue;
			float sum=0,q[8],mx=0;
			for(int k=0;k<8;k++){
				float dl=g*(k<4?1.0f:1.41421f),e=h[i]-h[I(x+DX[k],z+DZ[k])]-tg*dl;
				q[k]=e>0?e:0;sum+=q[k];if(q[k]>mx)mx=q[k];
			}
			if(sum<=0)continue;
			float mv=mx*0.42f*(mas?mas[i]:1);
			d[i]-=mv;
			for(int k=0;k<8;k++)if(q[k]>0)d[I(x+DX[k],z+DZ[k])]+=mv*q[k]/sum;
		}
		for(size_t i=0;i<(size_t)nx*nz;i++)h[i]+=d[i];
	}
	free(d);
}
static float rnd(unsigned*s){*s=*s*1664525u+1013904223u;return (*s>>8)*(1.0f/16777216.0f);}
// Gotas de lluvia que bajan, arrancan y sueltan: barrancos y abanicos
void lluvia(float*h,int nx,int nz,float g,long gotas,unsigned sem,float arranca,float suelta,int radio,const float*mas){
	unsigned s=sem*7919u+13u;
	int nb=0;static int bx[400],bz[400];static float bw[400];float tw=0;
	for(int z=-radio;z<=radio;z++)for(int x=-radio;x<=radio;x++){float d=sqrtf(x*x+z*z);if(d<=radio&&nb<400){bx[nb]=x;bz[nb]=z;bw[nb]=1-d/(radio+0.5f);tw+=bw[nb];nb++;}}
	for(int i=0;i<nb;i++)bw[i]/=tw;
	for(long n=0;n<gotas;n++){
		float x=rnd(&s)*(nx-4)+1.5f,z=rnd(&s)*(nz-4)+1.5f,dx=0,dz=0,v=1,ag=1,se=0;
		if(mas&&mas[I((int)x,(int)z)]<0.05f)continue;
		for(int p=0;p<90;p++){
			int ix=(int)x,iz=(int)z;float u=x-ix,w=z-iz;size_t i=I(ix,iz);
			float a=h[i],b=h[i+1],c=h[i+nx],d=h[i+nx+1];
			float gx=(b-a)*(1-w)+(d-c)*w,gz=(c-a)*(1-u)+(d-b)*u;
			float h0=a*(1-u)*(1-w)+b*u*(1-w)+c*(1-u)*w+d*u*w;
			dx=dx*0.08f-gx*0.92f;dz=dz*0.08f-gz*0.92f;
			float l=sqrtf(dx*dx+dz*dz);if(l<1e-5f)break;dx/=l;dz/=l;
			x+=dx;z+=dz;
			if(x<2||z<2||x>nx-3||z>nz-3)break;
			int jx=(int)x,jz=(int)z;float u2=x-jx,w2=z-jz;size_t j=I(jx,jz);
			float h1=h[j]*(1-u2)*(1-w2)+h[j+1]*u2*(1-w2)+h[j+nx]*(1-u2)*w2+h[j+nx+1]*u2*w2;
			float dh=h1-h0,cap=fmaxf(-dh/g,0.012f)*v*ag*5.0f*g;
			float k=mas?mas[i]:1;
			if(se>cap||dh>0){
				float q=dh>0?fminf(dh,se):(se-cap)*suelta;se-=q;q*=k;
				h[i]+=q*(1-u)*(1-w);h[i+1]+=q*u*(1-w);h[i+nx]+=q*(1-u)*w;h[i+nx+1]+=q*u*w;
			}else{
				float q=fminf((cap-se)*arranca,-dh)*k;se+=q;
				for(int e=0;e<nb;e++){int ex=ix+bx[e],ez=iz+bz[e];if(ex>0&&ez>0&&ex<nx-1&&ez<nz-1)h[I(ex,ez)]-=q*bw[e];}
			}
			v=sqrtf(fmaxf(0.0f,v*v-dh/g*0.35f));if(v>5)v=5;ag*=0.985f;
			if(ag<0.05f)break;
		}
	}
}
// Cuánto sol llega (0..1) con penumbra; (sx,sy,sz) apunta al sol
void sombra(const float*h,int nx,int nz,float g,float sx,float sy,float sz,float blando,float largo,float*o){
	float lh=sqrtf(sx*sx+sz*sz),ux=sx/lh,uz=sz/lh,tg=sy/lh;
	#pragma omp parallel for schedule(dynamic,8)
	for(int z=0;z<nz;z++)for(int x=0;x<nx;x++){
		float y0=h[I(x,z)]+0.12f,r=1,d=g*0.9f;
		while(d<largo){
			float px=x+ux*d/g,pz=z+uz*d/g;
			if(px<0||pz<0||px>=nx-1||pz>=nz-1)break;
			int ix=(int)px,iz=(int)pz;float u=px-ix,w=pz-iz;size_t i=I(ix,iz);
			float hh=(h[i]*(1-u)+h[i+1]*u)*(1-w)+(h[i+nx]*(1-u)+h[i+nx+1]*u)*w;
			float lib=(y0+tg*d-hh)/(d*blando+0.35f)*0.5f+0.5f;
			if(lib<r)r=lib;
			if(r<=0){r=0;break;}
			d+=g*(0.7f+d*0.012f);
		}
		o[I(x,z)]=r*r*(3-2*r);
	}
}
// Cuánto cielo se ve desde cada punto
void cielo(const float*h,int nx,int nz,float g,float largo,float*o){
	#pragma omp parallel for schedule(dynamic,8)
	for(int z=0;z<nz;z++)for(int x=0;x<nx;x++){
		float y0=h[I(x,z)],s=0;
		for(int k=0;k<12;k++){
			float a=k*0.5235988f+0.2f,ux=cosf(a),uz=sinf(a),m=0,d=g;
			while(d<largo){
				int ix=(int)lrintf(x+ux*d/g),iz=(int)lrintf(z+uz*d/g);
				if(ix<0||iz<0||ix>=nx||iz>=nz)break;
				float t=(h[I(ix,iz)]-y0)/d;if(t>m)m=t;
				d*=1.35f;
			}
			s+=1.0f/(1.0f+m*m);
		}
		o[I(x,z)]=s/12;
	}
}
// Para cada casilla, metros de ruta más cercanos y a qué lado (+ = izquierda). r = hasta dónde se mira
void cerca(const float*rx,const float*rz,int n,float paso,int nx,int nz,float x0,float z0,float g,float r,float*av,float*la){
	size_t N=(size_t)nx*nz;float*d2=malloc(N*4);
	for(size_t i=0;i<N;i++){d2[i]=1e18f;av[i]=0;la[i]=9999;}
	for(int k=0;k<n-1;k++){
		float ax=rx[k],az=rz[k],tx=rx[k+1]-ax,tz=rz[k+1]-az,l=sqrtf(tx*tx+tz*tz);tx/=l;tz/=l;
		int i0=(int)floorf((fminf(ax,rx[k+1])-r-x0)/g),i1=(int)ceilf((fmaxf(ax,rx[k+1])+r-x0)/g);
		int j0=(int)floorf((fminf(az,rz[k+1])-r-z0)/g),j1=(int)ceilf((fmaxf(az,rz[k+1])+r-z0)/g);
		if(i0<0)i0=0;if(j0<0)j0=0;if(i1>nx-1)i1=nx-1;if(j1>nz-1)j1=nz-1;
		for(int j=j0;j<=j1;j++)for(int i=i0;i<=i1;i++){
			float dx=x0+i*g-ax,dz=z0+j*g-az,s=dx*tx+dz*tz;s=s<0?0:s>l?l:s;
			float ex=dx-s*tx,ez=dz-s*tz,e=ex*ex+ez*ez;size_t q=I(i,j);
			if(e<d2[q]){d2[q]=e;av[q]=(k+s/l)*paso;la[q]=sqrtf(e)*((dx*tz-dz*tx)>=0?1:-1);}
		}
	}
	free(d2);
}
// Una foto rápida para mirar el relieve sin abrir el juego: el mismo cálculo de luz y aire que el shader
static void aire(const float*P,const float*d,float*o){
	// P: sol xyz(0-2) hor(3-5) cen(6-8) glow(9-11)
	float y=d[1]<0?0:d[1],k=1-expf(-y*4.2f),s=d[0]*P[0]+d[1]*P[1]+d[2]*P[2];if(s<0)s=0;
	float g=powf(s,5)*0.45f+powf(s,40)*0.5f;
	for(int i=0;i<3;i++)o[i]=lerp(P[3+i],P[6+i],k)+P[9+i]*g*(1-0.6f*k);
}
void vista(const float*h,const float*rgb,const float*som,const float*ao,int nx,int nz,float x0,float z0,float g,
	const float*H,const float*RGB,const float*SOM,const float*AO,int NX,int NZ,float X0,float Z0,float G,
	const float*cam,float yaw,float pit,float fov,int W,int A,const float*P,float*img){
	// P[12-14] luz del sol, [15-17] cielo, [18-20] rebote, 21 niebla, 22 alto de niebla, 23 caída, 24 niebla baja
	float cy=cosf(yaw),sy=sinf(yaw),cp=cosf(pit),sp=sinf(pit),t=tanf(fov*0.5f);
	#pragma omp parallel for schedule(dynamic,4)
	for(int j=0;j<A;j++)for(int i=0;i<W;i++){
		float u=-(2.0f*(i+0.5f)/W-1)*t*W/A,v=(1-2.0f*(j+0.5f)/A)*t;
		float a=cp-sp*v,b=sp+cp*v,d[3]={sy*a+cy*u,b,cy*a-sy*u};
		float l=sqrtf(d[0]*d[0]+d[1]*d[1]+d[2]*d[2]);d[0]/=l;d[1]/=l;d[2]/=l;
		float s=1,ps=0;float*o=img+3*((size_t)j*W+i),c[3];aire(P,d,c);
		int hit=0,cer=0;float hx=0,hz=0,pdy=1;
		while(s<9000){
			float x=cam[0]+d[0]*s,y=cam[1]+d[1]*s,z=cam[2]+d[2]*s,yy;
			float fx=(x-x0)/g,fz=(z-z0)/g;const float*T=h;int n=nx;int cc=1;
			if(fx<1||fz<1||fx>nx-3||fz>nz-3){fx=(x-X0)/G;fz=(z-Z0)/G;T=H;n=NX;cc=0;if(fx<1||fz<1||fx>NX-3||fz>NZ-3)break;}
			int ix=(int)fx,iz=(int)fz;float p=fx-ix,q=fz-iz;size_t k=(size_t)iz*n+ix;
			yy=(T[k]*(1-p)+T[k+1]*p)*(1-q)+(T[k+n]*(1-p)+T[k+n+1]*p)*q;
			float dy=y-yy;
			if(dy<0){float f=pdy/(pdy-dy);s=ps+(s-ps)*f;hx=cam[0]+d[0]*s;hz=cam[2]+d[2]*s;hit=1;cer=cc;break;}
			ps=s;pdy=dy;float st=dy*0.35f;float mi=0.25f+s*0.004f;s+=st>mi?st:mi;
			if(y>900&&d[1]>0)break;
		}
		if(hit){
			const float*T=cer?h:H,*C=cer?rgb:RGB,*S=cer?som:SOM,*O=cer?ao:AO;int n=cer?nx:NX;float gg=cer?g:G;
			float fx=(hx-(cer?x0:X0))/gg,fz=(hz-(cer?z0:Z0))/gg;int ix=(int)fx,iz=(int)fz;float p=fx-ix,q=fz-iz;size_t k=(size_t)iz*n+ix;
			#define B(M) ((M[k]*(1-p)+M[k+1]*p)*(1-q)+(M[k+n]*(1-p)+M[k+n+1]*p)*q)
			#define D(M,e) ((M[3*(k)+e]*(1-p)+M[3*(k+1)+e]*p)*(1-q)+(M[3*(k+n)+e]*(1-p)+M[3*(k+n+1)+e]*p)*q)
			float gx=0,gz=0;for(int e=0;e<4;e++){size_t w=k+(e&1)+(e>>1)*n;float pe=((e&1)?p:1-p)*((e>>1)?q:1-q);gx+=pe*(T[w+1]-T[w-1]);gz+=pe*(T[w+n]-T[w-n]);}
			gx/=2*gg;gz/=2*gg;float m=1/sqrtf(1+gx*gx+gz*gz),N[3]={-gx*m,m,-gz*m};
			float nl=N[0]*P[0]+N[1]*P[1]+N[2]*P[2];if(nl<0)nl=0;nl*=B(S);float oc=B(O),re=(1-N[1]*0.6f)*oc;
			float yh=cam[1]+d[1]*s;
			float k1=1-expf(-powf(s*P[21],1.25f)),ha=(P[22]-0.5f*(yh+cam[1]))/P[23];k1=1-(1-k1)*expf(-s*P[24]*(ha>4?expf(4):expf(ha))*(P[24]>0));
			for(int e=0;e<3;e++){float al=powf(D(C,e),2.2f);float L=al*(P[12+e]*nl+P[15+e]*oc*(0.55f+0.45f*N[1])+P[18+e]*re);c[e]=lerp(L,c[e],k1);}
		}
		for(int e=0;e<3;e++)o[e]=c[e];
	}
}
