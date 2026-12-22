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
