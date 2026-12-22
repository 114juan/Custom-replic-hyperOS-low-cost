/* franjas: reduce un dibujo K veces mas grande a su tamano final (z x z) para un panel LCD de franjas R,G,B.
   - la media se hace en luz lineal (en sRGB los bordes claros salen apagados y se ven los escalones)
   - cada color se toma justo donde esta su franja: rojo 1/3 de pixel a la izquierda, azul 1/3 a la derecha (triplica el detalle horizontal)
   - un poco de enfoque solo dentro del dibujo, para no dejar halo en el contorno
   gcc -O2 -shared -fPIC franjas.c -o franjas.so -lm */
#include <stdint.h>
#include <stdlib.h>
#include <math.h>
static float L[256];static unsigned char S[4097];static int listo;
static void tablas(void){for(int i=0;i<256;i++){double c=i/255.;L[i]=c<=.04045?c/12.92:pow((c+.055)/1.055,2.4);}for(int i=0;i<=4096;i++){double c=i/4096.;S[i]=(unsigned char)(255*(c<=.0031308?12.92*c:1.055*pow(c,1/2.4)-.055)+.5);}listo=1;}
/* ori, dst: ARGB32 de cairo (premultiplicado, sin huecos entre filas). desp: 1 con franjas, 0 sin ellas. fuerza: enfoque */
void franjas(const uint32_t*ori,int z,int K,uint32_t*dst,int desp,float fuerza){if(!listo)tablas();int T=z*K,n=z*z;float*c=malloc(n*3*sizeof*c),*a=malloc(n*3*sizeof*a);
  for(int y=0;y<z;y++)for(int x=0;x<z;x++)for(int k=0;k<3;k++){int x0=x*K+(desp?(k-1)*K/3:0),sh=16-8*k;double sc=0,sa=0;   /* k: 0 rojo, 1 verde, 2 azul */
    for(int j=y*K;j<(y+1)*K;j++)for(int i=x0;i<x0+K;i++){if(i<0||i>=T)continue;uint32_t p=ori[(size_t)j*T+i];unsigned al=p>>24;if(!al)continue;unsigned v=(p>>sh)&255;if(al<255){v=v*255/al;if(v>255)v=255;}sc+=L[v]*al;sa+=al;}
    c[(y*z+x)*3+k]=sc/(255.*K*K);a[(y*z+x)*3+k]=sa/(255.*K*K);}
  for(int y=0;y<z;y++)for(int x=0;x<z;x++){int i=y*z+x;float cob=a[i*3+1];float v[3];int dentro=x>0&&y>0&&x<z-1&&y<z-1;
    for(int dy=-1;dentro&&dy<=1;dy++)for(int dx=-1;dx<=1;dx++)if(a[(i+dy*z+dx)*3+1]<.999f)dentro=0;
    for(int k=0;k<3;k++){float t=c[i*3+k];if(dentro){float m=(c[(i-1)*3+k]+c[(i+1)*3+k]+c[(i-z)*3+k]+c[(i+z)*3+k])/4;t+=fuerza*(t-m);}v[k]=t<0?0:t>1?1:t;}
    int o[3],mx=0;for(int k=0;k<3;k++){o[k]=S[(int)(v[k]*4096+.5f)];if(o[k]>mx)mx=o[k];}
    int al=cob>=.999f?255:(int)(255*powf(cob,1/1.4f)+.5f);if(al<255&&al>0){for(int k=0;k<3;k++)if(o[k]>al)o[k]=al;}else if(!al)o[0]=o[1]=o[2]=0;(void)mx;
    dst[i]=(uint32_t)al<<24|o[0]<<16|o[1]<<8|o[2];}
  free(c);free(a);}
/* un dibujo suelto, sin placa detras, tiene que verse sobre el fondo negro del cajon y el gris del dock. o: ARGB32 de cairo, T x T.
   - si su contorno es gris oscuro, los grises se dan la vuelta (lo oscuro pasa a claro y al reves); los colores no se tocan
   - si trae su propia placa blanquecina, se le quita
   Devuelve 0 = como estaba, 1 = aclarado, 2 = sin su placa */
static float lum(float r,float g,float b){return .3f*r+.59f*g+.11f*b;}
static float sat(float r,float g,float b){float M=fmaxf(r,fmaxf(g,b)),m=fminf(r,fminf(g,b));return M<.02f?0:(M-m)*(M<.35f?M/.35f:1)/M;}
int suelta(uint32_t*o,int T){int x0=T,x1=0,y0=T,y1=0;long hay=0;for(int y=0;y<T;y++)for(int x=0;x<T;x++)if((o[y*T+x]>>24)>200){hay++;if(x<x0)x0=x;if(x>x1)x1=x;if(y<y0)y0=y;if(y>y1)y1=y;}
  if(!hay)return 0;int w=x1-x0+1,h=y1-y0+1,q=T/22;long osc=0,cla=0,n=0;double R=0,G=0,B=0;
  for(int y=y0;y<=y1;y+=2)for(int x=x0;x<=x1;x+=2){uint32_t p=o[y*T+x];if((p>>24)<=200)continue;   /* contorno: lo que tiene el vacio cerca */
    #define V(X,Y) ((X)<0||(Y)<0||(X)>=T||(Y)>=T||(o[(Y)*T+(X)]>>24)<120)
    if(!(V(x-q,y)||V(x+q,y)||V(x,y-q)||V(x,y+q)))continue;float a=(p>>24),r=((p>>16)&255)/a,g=((p>>8)&255)/a,b=(p&255)/a,l=lum(r,g,b),s=sat(r,g,b);n++;if(s<.36f&&l<.47f)osc++;if(s<.12f&&l>.8f){cla++;R+=r;G+=g;B+=b;}}
  int placa=abs(w-h)<w/9&&hay>.86*w*(double)h&&w>T*.6;
  if(placa&&cla>.7*n){R/=cla;G/=cla;B/=cla;float f[3]={(float)R,(float)G,(float)B};for(int i=0;i<T*T;i++){uint32_t p=o[i];float a=(p>>24)/255.f;if(a<=0)continue;if(a<.6f){o[i]=0;continue;}/* la sombra que echaba la placa */float c[3]={((p>>16)&255)/255.f/a,((p>>8)&255)/255.f/a,(p&255)/255.f/a},m=0;
      for(int k=0;k<3;k++){float d=c[k]>f[k]?(c[k]-f[k])/fmaxf(.25f,1-f[k]):(f[k]-c[k])/f[k];if(d>m)m=d;}m=m<.1f?0:fminf(1,(m-.1f)*1.6f);float na=a*m;uint32_t v=(uint32_t)(na*255+.5f)<<24;for(int k=0;k<3;k++){float z=m>0?f[k]+(c[k]-f[k])/m:0;z=z<0?0:z>1?1:z;v|=(uint32_t)(z*na*255+.5f)<<(16-8*k);}o[i]=v;}return 2;}
  if(placa||osc<.5*n)return 0;
  for(int i=0;i<T*T;i++){uint32_t p=o[i];int al=p>>24;if(al<110)continue;float a=al,r=((p>>16)&255)/a,g=((p>>8)&255)/a,b=(p&255)/a,l=lum(r,g,b),s=sat(r,g,b),k=s<.26f?1:s>.42f?0:(.42f-s)/.16f;if(k<=0)continue;
    float nl=.93f-.62f*l,m=.35f,c[3]={r,g,b};uint32_t v=(uint32_t)al<<24;for(int j=0;j<3;j++){float z=nl+(c[j]-l)*m;z=c[j]+(z-c[j])*k;z=z<0?0:z>1?1:z;v|=(uint32_t)(z*al+.5f)<<(16-8*j);}o[i]=v;}
  return 1;}
