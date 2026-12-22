/* hyper-ventanas: Alt+Tab estilo HyperOS. Lleva el orden de uso, captura miniaturas y controla el teclado.
   Habla con Quickshell: ordenes por stdin, avisos por stdout. Solo detecta Super, Tab y las teclas del propio selector. */
#include <X11/Xlib.h>
#include <X11/extensions/Xfixes.h>
#include <X11/extensions/Xdamage.h>
#include <X11/Xlib.h>
#include <X11/Xatom.h>
#include <X11/Xutil.h>
#include <X11/keysym.h>
#include <X11/XKBlib.h>
#include <X11/extensions/Xcomposite.h>
#include <X11/extensions/XInput2.h>
#include <X11/extensions/XShm.h>
#include <sys/ipc.h>
#include <sys/shm.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <poll.h>
#include <math.h>
#include <time.h>
#include <sys/stat.h>
#include <fcntl.h>
#include <errno.h>
#include <sys/ioctl.h>
#include <sound/asound.h>
#define MAX 64
#define AN 512   /* ancho util de miniatura: 1,5x la tarjeta, para que el zoom no se vea borroso */
#define PROP (340.0/191.0)
static Display *d; static Window root; static int xi;
static Atom A_lista,A_activa,A_nombre,A_utf8,A_estado,A_salta,A_oculta,A_plena,A_tipo,A_dock,A_escr,A_cerrar,A_csd;
/* da/df: vigilancia de cambios sobre su marco; sm y sh: la miniatura o la captura grande se han quedado viejas; hw,hh,th: medida y hora de la grande */
typedef struct { Window id; int ver; int viva; int hd; int x,y,w,h; double u0,v0,u1,v1; Damage da; Window df; int sm,sh,hw,hh; long long th; int ml; int op; } V;   /* ml: media pantalla en que estaba (1 izq, 2 der, 0 ninguna, -1 sin mirar) */
static V mru[MAX]; static int n; static int abierto,fijo,sel; static long long tmini,tlista,tsel,thd; static int imini; static Window tnueva; static long long ttapa=1; static int tapa=-1; static char dir[256];
static KeyCode kTab,kAltL,kAltR,kSupL,kSupR,kEsc,kRet,kIzq,kDer,kArr,kAba,kSup,kQ,kA,kCtl,kCtr; static Time hora; static long long tcap;
static int mudo(Display*x,XErrorEvent*e){(void)x;(void)e;return 0;}
static long long ms(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1000LL+t.tv_nsec/1000000;}
static unsigned char*prop(Window w,Atom a,Atom t,unsigned long*k){Atom rt;int f;unsigned long r;unsigned char*p=NULL;*k=0;
  if(XGetWindowProperty(d,w,a,0,4096,False,t,&rt,&f,k,&r,&p)!=Success)return NULL; if(!*k&&p){XFree(p);p=NULL;} return p;}
static int tiene(Window w,Atom a,Atom q){unsigned long k;int s=0;Atom*p=(Atom*)prop(w,a,XA_ATOM,&k);for(unsigned long i=0;i<k;i++)if(p[i]==q)s=1;if(p)XFree(p);return s;}
static int busca(Window w){for(int i=0;i<n;i++)if(mru[i].id==w)return i;return -1;}
static void borra(V*v){char f[320];if(v->da)XDamageDestroy(d,v->da);for(int k=0;k<2;k++)if(v->ver-k>0){snprintf(f,320,"%s/%lx-%d.ppm",dir,v->id,v->ver-k);unlink(f);}if(v->hd){snprintf(f,320,"%s/%lx-hd%d.ppm",dir,v->id,v->hd);unlink(f);}}
static void sincroniza(void){unsigned long k;Window*p=(Window*)prop(root,A_lista,XA_WINDOW,&k);for(int i=0;i<n;i++)mru[i].viva=0;
  for(unsigned long i=0;i<k;i++){Window w=p[i];if(tiene(w,A_estado,A_salta)||tiene(w,A_tipo,A_dock)||tiene(w,A_tipo,A_escr))continue;
    int j=busca(w);if(j<0&&n<MAX){j=n++;mru[j]=(V){.id=w,.viva=1,.sm=1,.sh=1,.ml=-1};}if(j>=0)mru[j].viva=1;}
  if(p)XFree(p);int m=0;for(int i=0;i<n;i++){if(mru[i].viva)mru[m++]=mru[i];else borra(&mru[i]);}n=m;}
static Window activa(void){unsigned long k;Window w=0,*p=(Window*)prop(root,A_activa,XA_WINDOW,&k);if(p){w=*p;XFree(p);}return w;}
static void alfrente(Window w){int i=busca(w);if(i<=0)return;V v=mru[i];memmove(mru+1,mru,i*sizeof(V));mru[0]=v;}
/* --- captura por memoria compartida */
static XShmSegmentInfo si; static XImage*im; static int SW,SH,OX,OY;   /* la pantalla del panel dentro del escritorio (con un monitor externo no es todo) */
static unsigned char*tmp;
static void prepara(void){if(SW<320||SH<240||OX<0||OY<0||OX+SW>DisplayWidth(d,0)||OY+SH>DisplayHeight(d,0)){OX=OY=0;SW=DisplayWidth(d,0);SH=DisplayHeight(d,0);}im=XShmCreateImage(d,DefaultVisual(d,0),24,ZPixmap,NULL,&si,SW+64,SH+64);
  si.shmid=shmget(IPC_PRIVATE,im->bytes_per_line*im->height,IPC_CREAT|0600);si.shmaddr=im->data=shmat(si.shmid,0,0);si.readOnly=False;XShmAttach(d,&si);XSync(d,False);shmctl(si.shmid,IPC_RMID,0);tmp=malloc((SW+64)*(SH+64)*3);}
static int toma(Drawable p,int prof,int x,int y,int w,int h){if(w>SW+64)w=SW+64;if(h>SH+64)h=SH+64;im->width=w;im->height=h;im->bytes_per_line=w*4;im->depth=prof;return XShmGetImage(d,p,im,x,y,AllPlanes);}
/* igual, pero por tiras con un respiro entre medias: leer una ventana entera para al servidor 11-16 ms y se perdia un fotograma.
   cede: si llega una orden o una tecla, lo deja y devuelve -1 */
static int tomalenta(Drawable p,int prof,int x,int y,int w,int h,int cede){if(w>SW+64)w=SW+64;if(h>SH+64)h=SH+64;int r=1;
  for(int k=0;k<h&&r==1;k+=96){im->data=si.shmaddr+(size_t)k*w*4;im->width=w;im->height=h-k<96?h-k:96;im->bytes_per_line=w*4;im->depth=prof;if(!XShmGetImage(d,p,im,x,y+k,AllPlanes))r=0;
    else if(k+96<h&&!cede)usleep(1200);else if(k+96<h){struct pollfd q={0,POLLIN,0};XEvent e;if(poll(&q,1,4)>0)r=-1;else if(XCheckMaskEvent(d,KeyPressMask,&e)){XPutBackEvent(d,&e);r=-1;}}}
  im->data=si.shmaddr;im->height=h;return r;}
static void guarda(const char*fn,const unsigned char*o,int w,int h){char t[340];snprintf(t,340,"%s.t",fn);FILE*g=fopen(t,"wb");if(!g)return;fprintf(g,"P6\n%d %d\n255\n",w,h);fwrite(o,1,(size_t)w*h*3,g);fclose(g);rename(t,fn);}
static void reduce(int w,int h,int tw,int th,unsigned char*o){ /* media por bloques */
  if(tw==w&&th==h){for(int y=0;y<h;y++){unsigned char*q=(unsigned char*)im->data+y*im->bytes_per_line,*s=o+y*w*3;for(int x=0;x<w;x++,q+=4,s+=3){s[0]=q[2];s[1]=q[1];s[2]=q[0];}}return;}
  for(int y=0;y<th;y++){int y0=y*h/th,y1=(y+1)*h/th;if(y1<=y0)y1=y0+1;for(int x=0;x<tw;x++){int x0=x*w/tw,x1=(x+1)*w/tw;if(x1<=x0)x1=x0+1;unsigned R=0,G=0,B=0,c=(x1-x0)*(y1-y0);
    for(int yy=y0;yy<y1;yy++){unsigned char*q=(unsigned char*)im->data+yy*im->bytes_per_line+x0*4;for(int xx=x0;xx<x1;xx++,q+=4){B+=q[0];G+=q[1];R+=q[2];}}
    unsigned char*s=o+(y*tw+x)*3;s[0]=R/c;s[1]=G/c;s[2]=B/c;}}}
/* rectangulo visible de la ventana (con su marco, sin sombras propias) y zona util sin barra de titulo */
static Window mide(V*v,int*px,int*py){Window f=v->id,pa,r,*ch;unsigned nc;XWindowAttributes a,fa;if(!XGetWindowAttributes(d,v->id,&a))return 0;
  for(;;){if(!XQueryTree(d,f,&r,&pa,&ch,&nc))return 0;if(ch)XFree(ch);if(pa==root||!pa)break;f=pa;}
  if(!XGetWindowAttributes(d,f,&fa))return 0;int ox=0,oy=0;Window t;if(f!=v->id)XTranslateCoordinates(d,v->id,f,0,0,&ox,&oy,&t);
  int x=0,y=0,w=fa.width,h=fa.height;unsigned long k;long*e=(long*)prop(v->id,A_csd,XA_CARDINAL,&k);if(e){if(k==4){x=ox+e[0];y=oy+e[2];w=a.width-e[0]-e[1];h=a.height-e[2]-e[3];ox=x;oy=y;a.width=w;a.height=h;}XFree(e);}
  if(w<40||h<40)return 0;v->x=fa.x+x-OX;v->y=fa.y+y-OY;v->w=w;v->h=h;v->u0=(double)(ox-x)/w;v->v0=(double)(oy-y)/h;v->u1=v->u0+(double)a.width/w;v->v1=v->v0+(double)a.height/h;if(v->u1>1)v->u1=1;if(v->v1>1)v->v1=1;
  *px=x;*py=y;return a.map_state==IsViewable?f:0;}
/* rectangulos visibles de las ventanas, de la de encima a la de debajo */
static void sitios(void){Window r,pa,*ch=NULL;unsigned nc=0;Window m[64];int k=0;for(int i=0;i<n&&k<64;i++){int a,b;m[k++]=mide(&mru[i],&a,&b);}
  printf("sitios [");int pri=1;if(XQueryTree(d,root,&r,&pa,&ch,&nc))for(int j=(int)nc-1;j>=0;j--)for(int i=0;i<k;i++)if(m[i]&&m[i]==ch[j]){printf("%s[%d,%d,%d,%d]",pri?"":",",mru[i].x,mru[i].y,mru[i].w,mru[i].h);pri=0;}
  if(ch)XFree(ch);printf("]\n");fflush(stdout);}
static void vigila(V*v,Window f){if(v->df==f&&v->da)return;if(v->da)XDamageDestroy(d,v->da);v->da=XDamageCreate(d,f,XDamageReportNonEmpty);v->df=f;v->sm=v->sh=1;}
/* hd: 1 = a tamano real; 3 = lo mismo sin prisa; 2 = miniatura sin prisa */
static int mitadde(V*v);
/* con la foto recien hecha en im: si la ventana lleva canal alfa pero esta pintada entera, se marca (_HYPER_OPACA) y el compositor
   deja de dibujar lo que tapa. Solo se escribe cuando cambia. Las esquinas no cuentan */
static void opaca(V*v,int prof,int w,int h){int op=1;if(prof==32)for(int y=3;y<h&&op;y+=9){unsigned char*q=(unsigned char*)im->data+(size_t)y*im->bytes_per_line;int m=y<20||y>h-20?20:2;for(int x=m;x<w-m;x+=11)if(q[x*4+3]<253){op=0;break;}}
  if(op+1==v->op)return;v->op=op+1;Atom a=XInternAtom(d,"_HYPER_OPACA",False);if(op){long s=1;XChangeProperty(d,v->id,a,XA_CARDINAL,32,PropModeReplace,(unsigned char*)&s,1);}else XDeleteProperty(d,v->id,a);XFlush(d);}
static int captura(int i,int hd){V*v=&mru[i];if(v->ml<0)v->ml=mitadde(v)+1;int px,py;Window f=mide(v,&px,&py);if(!f)return 0;XWindowAttributes fa;XGetWindowAttributes(d,f,&fa);
  int w=v->w,h=v->h;if(w>SW+64)w=SW+64;if(h>SH+64)h=SH+64;Pixmap p=XCompositeNameWindowPixmap(d,f);if(!p)return 0;vigila(v,f);XDamageSubtract(d,v->da,None,None);int ok=hd?tomalenta(p,fa.depth,px,py,w,h,hd>1):toma(p,fa.depth,px,py,w,h);XFreePixmap(d,p);if(ok<1){v->sm=v->sh=1;return ok;}opaca(v,fa.depth,w,h);if(hd==2)hd=0;
  char fn[320];if(hd){reduce(w,h,w,h,tmp);if(v->hd){snprintf(fn,320,"%s/%lx-hd%d.ppm",dir,v->id,v->hd);unlink(fn);}v->hd++;snprintf(fn,320,"%s/%lx-hd%d.ppm",dir,v->id,v->hd);guarda(fn,tmp,w,h);v->sh=0;v->hw=w;v->hh=h;v->th=ms();return 1;}
  v->sm=0;
  double cw=(v->u1-v->u0)*w,ch=(v->v1-v->v0)*h;if(cw>ch*PROP)cw=ch*PROP;double e=AN/cw;if(e>1)e=1;int tw=w*e,th=h*e;reduce(w,h,tw,th,tmp);
  int nv=v->ver+1;snprintf(fn,320,"%s/%lx-%d.ppm",dir,v->id,nv);guarda(fn,tmp,tw,th);if(v->ver>1){snprintf(fn,320,"%s/%lx-%d.ppm",dir,v->id,v->ver-1);unlink(fn);}v->ver=nv;return 1;}
static unsigned char*muestra;static const int filas[4]={18,42,63,84};   /* 4 filas de la foto de la pantalla, en % de alto */
static int evd,dentro;
/* app que se esta abriendo: hasta que pinta, su ventana contiene lo que habia detras. Se vigila lo que dibuja desde que se crea y la
   foto se hace cuando ha cubierto la ventana entera y lleva un momento quieta. Si al empezar a vigilarla ya estaba a la vista, el servidor
   manda un primer aviso de que ha cambiado ENTERA sin que la app haya pintado nada: ese no cuenta */
#define NC 16
#define NF 12
static struct{Window w;Damage da;int an,al,hechas,falso;long long t0,t1,tu;unsigned char c[NC*NF];}nv[24];static int nnv;static long long tn0;static unsigned long degestor;
static void nvcrea(Window w){if(!degestor){unsigned long q;Window*p=(Window*)prop(root,XInternAtom(d,"_NET_SUPPORTING_WM_CHECK",False),XA_WINDOW,&q);degestor=p&&q?*p>>21:1;if(p)XFree(p);}
  if(w>>21==degestor)return;for(int q=0;q<24;q++)if(nv[q].w==w)memset(&nv[q],0,sizeof nv[q]);   /* un marco de xfwm4, no una app */
  int k=nnv++%24;if(nv[k].da)XDamageDestroy(d,nv[k].da);memset(&nv[k],0,sizeof nv[k]);nv[k].w=w;nv[k].t0=ms();XWindowAttributes a;XGrabServer(d);
  if(XGetWindowAttributes(d,w,&a)){nv[k].falso=a.map_state==IsViewable;nv[k].da=XDamageCreate(d,w,XDamageReportRawRectangles);}XUngrabServer(d);XFlush(d);}
static void nvborra(Window w){for(int k=0;k<24;k++)if(!w||nv[k].w==w){if(nv[k].da&&!w)XDamageDestroy(d,nv[k].da);memset(&nv[k],0,sizeof nv[k]);}}
static int nvpinta(XDamageNotifyEvent*e){for(int k=0;k<24;k++)if(nv[k].da&&nv[k].da==e->damage){int an=e->geometry.width,al=e->geometry.height;XRectangle r=e->area;
    if(nv[k].falso==1){nv[k].falso=2;return 1;}
  if(an!=nv[k].an||al!=nv[k].al){nv[k].an=an;nv[k].al=al;nv[k].hechas=0;nv[k].t1=0;memset(nv[k].c,0,NC*NF);}
  for(int f=0;f<NF;f++){int y=(2*f+1)*al/(2*NF);if(y<r.y||y>=r.y+r.height)continue;for(int c=0;c<NC;c++){int x=(2*c+1)*an/(2*NC);if(x>=r.x&&x<r.x+r.width&&!nv[k].c[f*NC+c]){nv[k].c[f*NC+c]=1;nv[k].hechas++;}}}
  if(!nv[k].tu||(long long)r.width*r.height*20>=(long long)an*al)nv[k].tu=ms();   /* un menu o el cursor no cuentan como seguir pintando */
  if(!nv[k].t1&&nv[k].hechas*100>=NC*NF*92)nv[k].t1=nv[k].tu=ms();return 1;}return 0;}
/* sigue teniendo dentro lo mismo que habia detras en la foto de la pantalla: no ha pintado */
static int fantasma(Window w){int i=busca(w),px,py;if(i<0||!muestra)return 0;V*v=&mru[i];Window f=mide(v,&px,&py);if(!f)return 1;XWindowAttributes fa;if(!XGetWindowAttributes(d,f,&fa))return 0;Pixmap p=XCompositeNameWindowPixmap(d,f);if(!p)return 0;int mal=0,tot=0;
  int x0=v->x+v->u0*v->w+4,x1=v->x+v->u1*v->w-4,y0=v->y+v->v0*v->h+2,y1=v->y+v->v1*v->h-2;if(x0<0)x0=0;if(x1>SW)x1=SW;
  for(int k=0;k<4;k++){int y=SH*filas[k]/100;if(y<y0||y>=y1||x1-x0<20)continue;if(!toma(p,fa.depth,px+x0-v->x,py+y-v->y,x1-x0,1))break;
    for(int x=0;x<x1-x0;x+=5){unsigned char*q=(unsigned char*)im->data+x*4,*m=muestra+(k*SW+x0+x)*3;tot++;if(abs(q[2]-m[0])+abs(q[1]-m[1])+abs(q[0]-m[2])>30)mal++;}}
  XFreePixmap(d,p);return tot&&mal*100<tot*4;}
/* Chrome y parecidos empiezan pintando su ventana entera TRANSPARENTE y dibujan medio segundo despues: mas de la mitad sin color = aun no */
static int hueca(Window w){int i=busca(w),px,py;if(i<0)return 0;V*v=&mru[i];Window f=mide(v,&px,&py);if(!f)return 1;XWindowAttributes fa;if(!XGetWindowAttributes(d,f,&fa)||fa.depth!=32)return 0;Pixmap p=XCompositeNameWindowPixmap(d,f);if(!p)return 0;int cl=0,tot=0,an=v->w>SW?SW:v->w;
  for(int k=0;k<4;k++){if(!toma(p,32,px,py+v->h*filas[k]/100,an,1))break;for(int x=4;x<an-4;x+=9){tot++;if(((unsigned char*)im->data)[x*4+3]<96)cl++;}}
  XFreePixmap(d,p);return tot&&cl*2>tot;}
/* ms que faltan para poder fotografiarla (0 = ya) */
static int nvlista(Window w){long long h=ms();if(h-tn0>4000)return 0;for(int k=0;k<24;k++)if(nv[k].w==w){if(!nv[k].tu)return nv[k].falso&&h-nv[k].t0>250&&(!fantasma(w)||h-nv[k].t0>2500)?0:nv[k].falso?40:16;long long q=h-nv[k].tu;
    if(nv[k].t1){long long f=50-q,g=nv[k].t1+220-h;if(g<f)f=g;return f>0?f:0;}
    return nv[k].hechas*2>=NC*NF?(q>=250?0:16):(q>=700?0:16);}
  return h-tn0<250?16:0;}
static int nvfalta(Window w){int f=nvlista(w);return f?f:ms()-tn0<4000&&hueca(w)?20:0;}
/* la captura grande que ya hay sirve si no ha cambiado nada, o si es de hace poco: un contenido algo viejo durante medio segundo no se nota, un tiron si */
static int sirve(V*v,long long edad){int a,b;return v->hd&&mide(v,&a,&b)&&v->hw==v->w&&v->hh==v->h&&(!v->sh||ms()-v->th<edad);}
static void grande(int i,int prisa){V*v=&mru[i];if(!sirve(v,prisa?60000:0)&&captura(i,prisa?1:3)<1)return;printf("hd %lx %d\n",v->id,v->hd);fflush(stdout);}
/* foto de la pantalla y su version desenfocada, calculada una sola vez */
static Window capa(Window w,int prof); static Window escen;
/* el escenario siempre por encima del dock y la barra: asi es lo unico que dibuja la grafica */
static void sube(void){XWindowAttributes a;if(!escen||!XGetWindowAttributes(d,escen,&a)||a.width*10<SW*9)escen=capa(root,0);if(escen){XRaiseWindow(d,escen);XFlush(d);}}
/* la barra se dibuja viva encima de la foto: se borra de ella poniendo lo que tiene detras (el color de la ventana, o el fondo de pantalla con su sombra) */
#define BARRA 30
static long tono;static int tapa;
static void sinbarra(void){if(tapa==2)return;if(tono>=0){for(int y=0;y<BARRA;y++){unsigned*q=(unsigned*)(im->data+y*im->bytes_per_line);for(int x=0;x<SW;x++)q[x]=tono;}return;}
  Window r,p,*c=NULL,f=0;unsigned k;if(!XQueryTree(d,root,&r,&p,&c,&k))return;for(unsigned i=0;i<k&&!f;i++){if(tiene(c[i],A_tipo,A_escr))f=c[i];else{Window q,w,*h=NULL;unsigned m;if(XQueryTree(d,c[i],&q,&w,&h,&m)){for(unsigned j=0;j<m&&!f;j++)if(tiene(h[j],A_tipo,A_escr))f=c[i];if(h)XFree(h);}}}if(c)XFree(c);   /* xfwm4 la mete en un marco */
  XWindowAttributes a;if(!f||!XGetWindowAttributes(d,f,&a)||a.map_state!=IsViewable||a.x>OX||a.y>OY||a.x+a.width<OX+SW||a.depth<24)return;
  Pixmap px=XCompositeNameWindowPixmap(d,f);XImage*g=px?XGetImage(d,px,OX-a.x,OY-a.y,SW,BARRA,AllPlanes,ZPixmap):NULL;if(g){for(int y=0;y<BARRA;y++){unsigned char*q=(unsigned char*)im->data+y*im->bytes_per_line,*o=(unsigned char*)g->data+y*g->bytes_per_line;float l=1-.4f*(1-(y+.5f)/BARRA);for(int x=0;x<SW*4;x++)q[x]=o[x]*l+.5f;}XDestroyImage(g);}if(px)XFreePixmap(d,px);}
static int nfoto,fresca; static void foto(int limpia){long long t=ms();sube();char fn[320];if(!toma(root,24,OX,OY,SW,SH))return;if(limpia)sinbarra();for(int k=0;k<2&&nfoto-k>0;k++)if(k){snprintf(fn,320,"%s/pantalla-%d.ppm",dir,nfoto-k);unlink(fn);snprintf(fn,320,"%s/borrosa-%d.ppm",dir,nfoto-k);unlink(fn);}
  nfoto++;int bw=SW/8,bh=SH/8;static unsigned char*b,*c;if(!b){b=malloc(bw*bh*3);c=malloc(bw*bh*3);}reduce(SW,SH,bw,bh,b);
  for(int q=0;q<3;q++){for(int y=0;y<bh;y++)for(int x=0;x<bw;x++)for(int k=0;k<3;k++){int s=0,m=0;for(int z=-4;z<=4;z++){int X=x+z;if(X>=0&&X<bw){s+=b[(y*bw+X)*3+k];m++;}}c[(y*bw+x)*3+k]=s/m;}
    for(int y=0;y<bh;y++)for(int x=0;x<bw;x++)for(int k=0;k<3;k++){int s=0,m=0;for(int z=-4;z<=4;z++){int Y=y+z;if(Y>=0&&Y<bh){s+=c[(Y*bw+x)*3+k];m++;}}b[(y*bw+x)*3+k]=s/m;}}
  snprintf(fn,320,"%s/borrosa-%d.ppm",dir,nfoto);guarda(fn,b,bw,bh);reduce(SW,SH,SW,SH,tmp);if(!muestra)muestra=malloc(4*SW*3);for(int k=0;k<4;k++)memcpy(muestra+k*SW*3,tmp+(size_t)(SH*filas[k]/100)*SW*3,SW*3);snprintf(fn,320,"%s/pantalla-%d.ppm",dir,nfoto);guarda(fn,tmp,SW,SH);printf("foto %d %d\n",nfoto,(int)(ms()-t));fflush(stdout);}
static void json(const char*s){putchar('"');for(;*s;s++){unsigned char c=*s;if(c=='"'||c=='\\')printf("\\%c",c);else if(c<32)putchar(' ');else putchar(c);}putchar('"');}
static Window act,pend,ult,deuda;   /* deuda: la que toca aunque aun no se haya activado (Alt+Tab repetido deprisa) */
static long long tpend,tult,tpuesta;static int retenida,espera_;
static void lista(const char*que){printf("%s {\"sel\":%d,\"foto\":%d,\"fijo\":%s,\"v\":[",que,sel,fresca,fijo?"true":"false");
  for(int i=0;i<n;i++){unsigned long k;char*t=(char*)prop(mru[i].id,A_nombre,A_utf8,&k),*t2=NULL;if(!t)XFetchName(d,mru[i].id,&t2);XClassHint c={0};XGetClassHint(d,mru[i].id,&c);
    int px,py;mide(&mru[i],&px,&py);if(!i)act=ult&&ms()-tult<400&&busca(ult)>=0?ult:activa();V*v=&mru[i];printf("%s{\"act\":%d,\"min\":%d,\"id\":\"%lx\",\"ver\":%d,\"gx\":%d,\"gy\":%d,\"gw\":%d,\"gh\":%d,\"u0\":%.4f,\"v0\":%.4f,\"u1\":%.4f,\"v1\":%.4f,\"titulo\":",i?",":"",v->id==act&&v->w>0,tiene(v->id,A_estado,A_oculta),v->id,v->ver,v->x,v->y,v->w,v->h,v->u0,v->v0,v->u1,v->v1);json(t?t:t2?t2:"");printf(",\"clase\":");json(c.res_class?c.res_class:"");printf(",\"inst\":");json(c.res_name?c.res_name:"");printf("}");
    if(t)XFree(t);if(t2)XFree(t2);if(c.res_class)XFree(c.res_class);if(c.res_name)XFree(c.res_name);}
  printf("]}\n");fflush(stdout);}
static void mensaje(Window w,Atom a,long l0,long l1){XEvent e={0};e.xclient.type=ClientMessage;e.xclient.window=w;e.xclient.message_type=a;e.xclient.format=32;e.xclient.data.l[0]=l0;e.xclient.data.l[1]=l1;XSendEvent(d,root,False,SubstructureNotifyMask|SubstructureRedirectMask,&e);XFlush(d);}
/* Al soltar Alt+Tab la ventana elegida no se activa en el acto: cambiarla hace redibujar a dos programas y al gestor de ventanas, y eso
   se comia un fotograma en plena carrera (medido: 41-46 ms; sin activar, 18). Se activa cuando el panel avisa de que casi ha llegado
   ("lleva"). Entre tanto el teclado queda retenido: si se pulsa algo, se activa ya y la tecla se le entrega a la ventana nueva. */
static unsigned long serie;   /* peticion con la que se retuvo el teclado: lo de antes no esta retenido y no se puede "devolver" */
static void devuelve(void){XAllowEvents(d,retenida?ReplayKeyboard:AsyncKeyboard,CurrentTime);XUngrabKeyboard(d,CurrentTime);retenida=0;XFlush(d);}   /* soltarlo SIEMPRE, aunque no hubiera nada que devolver */
/* una ventana minimizada vuelve creciendo desde el dock (picom, disparador show): la capa no se retira hasta que ha terminado */
static int crece;static void lleva(void){if(!pend)return;ult=pend;{int i=busca(ult);crece=i>=0&&mru[i].ver>0&&tiene(ult,A_estado,A_oculta)?360:0;}tult=ms();pend=0;tpend=0;espera_=1;tpuesta=ms()+160+crece;mensaje(ult,A_activa,2,hora);}
static void puesta(void){tpuesta=0;puts("puesta");fflush(stdout);}
static void libera(void){if(pend||espera_){lleva();espera_=0;devuelve();if(tpuesta)puesta();}}   /* llega otra orden a medias */
static void elige(Window w){int ya=w==activa();serie=NextRequest(d);
  if(ya||XGrabKeyboard(d,root,False,GrabModeAsync,GrabModeSync,CurrentTime)!=GrabSuccess){XUngrabKeyboard(d,CurrentTime);ult=w;tult=ms();mensaje(w,A_activa,2,hora);puts("puesta");}
  else{const char*l=getenv("HYPER_LENTO");XAllowEvents(d,SyncKeyboard,CurrentTime);retenida=0;pend=w;tpend=ms()+(long long)(1100*(l&&atof(l)>0?atof(l):1));XFlush(d);}}
static void termina(int activar){if(!abierto)return;abierto=0;Window debe=deuda;deuda=0;if(activar&&sel>=0&&sel<n){printf("fin %d\n",sel);elige(mru[sel].id);}
  else{XUngrabKeyboard(d,CurrentTime);if(debe&&debe!=activa()&&busca(debe)>=0){ult=debe;tult=ms();mensaje(ult,A_activa,2,hora);}printf("cancela\n");}fflush(stdout);}
static int abajo(KeyCode a,KeyCode b){char m[32];XQueryKeymap(d,m);return (m[a/8]>>(a%8)&1)||(m[b/8]>>(b%8)&1);}
/* ¿se ve entera? (dos ventanas lado a lado): entonces un toque de Alt+Tab solo le pasa el foco, no hay nada que traer */
static int alavista(int i){V*v=&mru[i];int a,b;unsigned long k;if(tiene(v->id,A_estado,A_oculta)||!mide(v,&a,&b))return 0;Window*p=(Window*)prop(root,XInternAtom(d,"_NET_CLIENT_LIST_STACKING",False),XA_WINDOW,&k);if(!p)return 0;
  int si=0;for(long q=(long)k-1;q>=0;q--){if(p[q]==v->id){si=1;break;}int j=busca(p[q]);if(j<0||tiene(p[q],A_estado,A_oculta))continue;V*o=&mru[j];if(!mide(o,&a,&b))continue;
    if(o->x<v->x+v->w-6&&v->x<o->x+o->w-6&&o->y<v->y+v->h-6&&v->y<o->y+o->h-6)break;}
  XFree(p);return si;}
static void abre(int f,int atras){if(pend){deuda=ult=pend;tult=ms();pend=0;tpend=0;retenida=0;}else libera();sincroniza();Window w=ult&&ms()-tult<400&&busca(ult)>=0?ult:activa();if(w)alfrente(w);fijo=f;abierto=1;sel=n>1?(atras?n-1:1):0;if(f)sel=0;
  if(XGrabKeyboard(d,root,False,GrabModeAsync,GrabModeAsync,CurrentTime)!=GrabSuccess&&!f){XSync(d,False);}
  if(!f&&!dentro&&sel>0&&!abajo(kAltL,kAltR)&&alavista(sel)){abierto=0;deuda=0;XUngrabKeyboard(d,CurrentTime);ult=mru[sel].id;tult=ms();mensaje(ult,A_activa,2,hora);return;}
  fresca=!dentro;if(fresca)foto(1);   /* si la capa sigue en pantalla no hace falta otra foto (y costaba dos fotogramas) */
  if(!f&&!abajo(kAltL,kAltR)){lista("rapido");termina(1);return;}
  lista("abre");tmini=ms()+660;imini=0;tsel=ms()+950;}
static void mueve(int k){if(n<1)return;tsel=ms()+280;sel=((sel+k)%n+n)%n;printf("sel %d\n",sel);fflush(stdout);}
static void cierra(int i){if(i>=0&&i<n){if(abierto){printf("cerrando %lx\n",mru[i].id);fflush(stdout);if(tmini)tmini=ms()+900;if(tsel)tsel=ms()+1000;}   /* las fotos, cuando las tarjetas ya esten quietas */mensaje(mru[i].id,A_cerrar,hora,2);}}
/* tecla mantenida: el teclado la repite ~25 veces por segundo, y el recuadro daba vueltas sin llegar a ningun sitio. En una repeticion el «soltar» y el
   «pulsar» llevan la misma hora exacta. Con Tab o las flechas mantenidas se avanza a paso tranquilo (el recuadro llega antes de volver a salir) y se
   para en la ultima; lo demas (cerrar, Esc, Win+Tab) no se repite */
static KeyCode ksolt;static Time tsolt;static long long trep;
static int repite(XKeyEvent*e,int may){KeyCode k=e->keycode;long long h=ms();if(k!=ksolt||e->time-tsolt>1){trep=h+(abierto?560:980);return 0;}
  if(!abierto||h<trep||(k==kTab?(fijo&&(e->state&Mod4Mask))||(may?sel<1:sel+1>=n):k!=kIzq&&k!=kDer))return 1;trep=h+450;return 0;}
static void tecla(XKeyEvent*e){hora=e->time;KeyCode k=e->keycode;int may=e->state&ShiftMask;if(repite(e,may))return;
  if(!abierto){if(k==kTab)abre((e->state&Mod4Mask)!=0,may);else if(k==kA){puts("control");fflush(stdout);}return;}
  if(k==kTab){if(fijo&&(e->state&Mod4Mask))termina(0);else mueve(may?-1:1);}
  else if(k==kEsc)termina(0);else if(k==kRet)termina(1);
  else if(k==kIzq){int c=n>2?2:1;if(sel+c<n)mueve(c);}else if(k==kDer){int c=n>2?2:1;if(sel>=c)mueve(-c);}
  else if(k==kArr){if(n>2&&sel%2)mueve(-1);}else if(k==kAba){if(n>2&&!(sel%2)&&sel+1<n)mueve(1);}
  else if(k==kSup||k==kQ)cierra(sel);}
/* da el teclado a la capa visible del panel y lo devuelve al cerrarla */
static Window previa;static Window capa(Window w,int prof){Window r,p,*c=NULL,f=0;unsigned k;if(!XQueryTree(d,w,&r,&p,&c,&k))return 0;
  for(int i=(int)k-1;i>=0&&!f;i--){XWindowAttributes a;if(!XGetWindowAttributes(d,c[i],&a)||a.map_state!=IsViewable)continue;unsigned long nk;char*t=(char*)prop(c[i],A_nombre,A_utf8,&nk);
    if(t&&!strcmp(t,"quickshell")&&a.width*10>=SW*9&&a.width<=SW&&a.height>=SH&&a.y<OY+100)f=c[i];if(t)XFree(t);if(!f&&prof<1)f=capa(c[i],prof+1);}if(c)XFree(c);return f;}
/* la ventana grande del panel (siempre la misma mientras vive el panel) y su entrada y salida de la pantalla. Se mueve desde aqui porque
   Quickshell, al mover un panel, lo encoge a 1x1 y lo devuelve a su tamano: picom rehace su imagen y se ven tirones y destellos negros */
static Window esc_;static Window escenario(void){XWindowAttributes a;if(!esc_||!XGetWindowAttributes(d,esc_,&a))esc_=capa(root,0);return esc_;}
/* la capa solo entra cuando lo que tiene dibujado es la foto de ahora: el aviso de cuadro entregado llega antes que el dibujo y asomaba la pantalla de la vez anterior */
static long long tve,tve0;static int vemal;
static int vecapa(void){Window w=escenario();if(!w||!muestra)return 1;Pixmap p=XCompositeNameWindowPixmap(d,w);if(!p)return 1;int mal=0,tot=0;
  for(int k=0;k<4;k++){if(!toma(p,24,0,SH*filas[k]/100,SW,1)){XFreePixmap(d,p);return 1;}for(int x=3;x<SW;x+=7){unsigned char*q=(unsigned char*)im->data+x*4,*m=muestra+(k*SW+x)*3;tot++;if(abs(q[2]-m[0])+abs(q[1]-m[1])+abs(q[0]-m[2])>36)mal++;}}
  XFreePixmap(d,p);vemal=mal*100/tot;return vemal<4;}
static void ve(void){int b=vecapa();long long h=ms();if(!b&&h-tve0<110){tve=h+4;return;}tve=0;printf("ve %d %d %d\n",b,(int)(h-tve0),vemal);fflush(stdout);}
static void pon(int y){Window w=escenario();if(w){XMoveWindow(d,w,OX,y?y:OY);XFlush(d);}}
static void foco(int dar){Window f;int rv;XGetInputFocus(d,&f,&rv);if(dar){Window c=escenario();if(c&&c!=f){previa=f;XSetInputFocus(d,c,RevertToPointerRoot,CurrentTime);}}
  else{Window a=activa();if(previa>1&&(f<=1||f==root||escenario()==f||!a||a==previa||busca(a)<0))XSetInputFocus(d,previa,RevertToPointerRoot,CurrentTime);previa=0;}XSync(d,False);printf("foco %lx\n",f);fflush(stdout);}
static void escritorio(int s);
/* Win+arriba y Win+abajo como en Windows: normal <-> maximizada, y de normal a minimizada */
static void subebaja(int sube_){Window w=activa();if(!w||busca(w)<0)return;unsigned long k=0;int hor=0,ver=0,plena=0;Atom mh=XInternAtom(d,"_NET_WM_STATE_MAXIMIZED_HORZ",False),mv=XInternAtom(d,"_NET_WM_STATE_MAXIMIZED_VERT",False),*s=(Atom*)prop(w,A_estado,XA_ATOM,&k);
  if(s){for(unsigned long i=0;i<k;i++){hor|=s[i]==mh;ver|=s[i]==mv;plena|=s[i]==A_plena;}XFree(s);}
  if(plena||(sube_&&hor&&ver))return;if(!sube_&&!(hor&&ver)){XIconifyWindow(d,w,DefaultScreen(d));XFlush(d);return;}
  XEvent e={0};e.xclient.type=ClientMessage;e.xclient.window=w;e.xclient.message_type=A_estado;e.xclient.format=32;e.xclient.data.l[0]=sube_;e.xclient.data.l[1]=mh;e.xclient.data.l[2]=mv;e.xclient.data.l[3]=2;XSendEvent(d,root,False,SubstructureRedirectMask|SubstructureNotifyMask,&e);XFlush(d);}
/* pantalla dividida: tras Win+izquierda/derecha, si la ventana ha quedado en media pantalla y la otra mitad esta libre, el panel ofrece las demas */
static long long tmitad,tlado;static Window wlado;
static int mitadde(V*v){int a,b;if(!mide(v,&a,&b)||abs(v->w-SW/2)>4||v->h<SH*4/5||v->y>40)return -1;return v->x<=4?0:abs(v->x-SW/2)<=4?1:-1;}
static void pareja(void);
static void mitad(void){pareja();Window w=activa();int i=busca(w);if(i<0||dentro||abierto)return;int l=mitadde(&mru[i]),k=0;mru[i].ml=l+1;if(l<0)return;alfrente(w);
  for(int j=1;j<n;j++){if(tiene(mru[j].id,A_estado,A_oculta))continue;if(!k&&mitadde(&mru[j])==1-l)return;k++;if(captura(j,0)<0)continue;}
  if(!k)return;lista("lista");printf("mitad %d %lx\n",l,w);fflush(stdout);}
/* coloca la ventana entre x0 y x1, a toda la altura; activar=0: sin quitarle el foco a nadie */
static void coloca(int i,int x0,int x1,int activar){Window w=mru[i].id;unsigned long k;XEvent e={0};e.xclient.type=ClientMessage;e.xclient.window=w;e.xclient.message_type=A_estado;e.xclient.format=32;e.xclient.data.l[0]=0;
  e.xclient.data.l[1]=XInternAtom(d,"_NET_WM_STATE_MAXIMIZED_HORZ",False);e.xclient.data.l[2]=XInternAtom(d,"_NET_WM_STATE_MAXIMIZED_VERT",False);e.xclient.data.l[3]=2;XSendEvent(d,root,False,SubstructureRedirectMask|SubstructureNotifyMask,&e);
  if(activar){ult=w;tult=ms();mensaje(w,A_activa,2,CurrentTime);XSync(d,False);usleep(25000);}   /* que el gestor ponga antes su marco */
  long*m=(long*)prop(w,XInternAtom(d,"_NET_FRAME_EXTENTS",False),XA_CARDINAL,&k);int iz=0,de=0,ar=0,ab=0;if(m){if(k>3){iz=m[0];de=m[1];ar=m[2];ab=m[3];}XFree(m);}
  long*g=(long*)prop(w,A_csd,XA_CARDINAL,&k);int gi=0,gd=0,gr=0,gb=0;if(g){if(k>3){gi=g[0];gd=g[1];gr=g[2];gb=g[3];}XFree(g);}
  XEvent q={0};q.xclient.type=ClientMessage;q.xclient.window=w;q.xclient.message_type=XInternAtom(d,"_NET_MOVERESIZE_WINDOW",False);q.xclient.format=32;q.xclient.data.l[0]=NorthWestGravity|(15<<8)|(2<<12);
  q.xclient.data.l[1]=OX+x0-gi;q.xclient.data.l[2]=OY-gr;q.xclient.data.l[3]=x1-x0-iz-de+gi+gd;q.xclient.data.l[4]=SH-ar-ab+gr+gb;XSendEvent(d,root,False,SubstructureRedirectMask|SubstructureNotifyMask,&q);XFlush(d);}
static Window par[2];static int corte;   /* las dos ventanas que comparten pantalla y por donde se parten */
static void ponlado(int i,int der){coloca(i,der?SW/2:0,der?SW:SW/2,1);wlado=mru[i].id;tlado=ms()+240;mru[i].ml=der+1;}
/* se ha movido el borde comun: la otra ventana ocupa lo que queda */
static int minimo(int i){XSizeHints h={0};long s;int m=0;if(XGetWMNormalHints(d,mru[i].id,&h,&s)){if(h.flags&PMinSize)m=h.min_width;else if(h.flags&PBaseSize)m=h.base_width;}return (m<SW/4?SW/4:m)+3;}   /* hasta donde se deja estrechar */
static int reparte(int i){V*v=&mru[i];int a,b;if(!par[0]||!par[1])return 0;int l=v->id==par[0]?0:v->id==par[1]?1:-1;if(l<0)return 0;int o=busca(par[1-l]);if(o<0||tiene(par[1-l],A_estado,A_oculta)||!mide(v,&a,&b)||!mide(&mru[o],&a,&b)){par[0]=0;return 0;}
  V*q=&mru[o];int mio=l?v->x:v->x+v->w,suyo=l?q->x+q->w:q->x,fuera=l?SW-v->x-v->w:v->x;
  if(abs(suyo-corte)>8||abs(fuera)>8||v->h<SH*4/5||q->h<SH*4/5){par[0]=0;return 0;}   /* ya no estan lado a lado */
  if(abs(mio-corte)<=3)return 0;int c=mio,li=minimo(l?o:i),ls=SW-minimo(l?i:o);if(c>ls)c=ls;if(c<li)c=li;corte=c;coloca(o,l?0:c,l?c:SW,0);if(c!=mio)coloca(i,l?c:0,l?SW:c,0);return 1;}
static void pareja(void){int q[2]={-1,-1};for(int i=0;i<n&&i<4;i++){if(tiene(mru[i].id,A_estado,A_oculta))continue;int l=mitadde(&mru[i]);if(l<0)break;if(q[l]<0)q[l]=i;}if(q[0]>=0&&q[1]>=0){par[0]=mru[q[0]].id;par[1]=mru[q[1]].id;corte=SW/2;}}
/* al soltar el raton: si la ventana activa acaba de quedar en media pantalla (arrastrada al borde), igual que con Win+flecha */
static long long tsuelta;static void suelta(void){Window w=activa();int i=busca(w);if(i<0||dentro||abierto)return;if(reparte(i))return;pareja();int l=mitadde(&mru[i])+1,a=mru[i].ml;mru[i].ml=l;if(l&&a>=0&&a!=l)tmitad=ms()+400;}   /* 400: que termine de colocarse */
static int vigilando;   /* con algo desplegado desde la barra, se avisa de cada clic para poder recogerlo */
static void orden(char*s){char c[32];unsigned long id=0;if(sscanf(s,"%31s %lx",c,&id)<1)return;int i=busca(id);
  if(!strcmp(c,"escritorio+")||!strcmp(c,"escritorio-")){escritorio(c[10]=='+'?1:-1);return;}if(!strcmp(c,"arriba")||!strcmp(c,"abajo")){subebaja(c[1]=='r');return;}if(!strcmp(c,"ve")){tve0=ms();ve();return;}if(!strcmp(c,"entra")){dentro=1;pon(0);return;}if(!strcmp(c,"sale")){dentro=0;pon(3000);thd=ms()+900;return;}
  if(!strcmp(c,"vigila")){vigilando=id;return;}
  if(!strcmp(c,"lleva")){lleva();return;}if(!strcmp(c,"mitad")){tmitad=ms()+560;return;}if(!strcmp(c,"lado")&&i>=0){int l=0;sscanf(s,"%*s %*s %d",&l);ponlado(i,l);return;}if(!strcmp(c,"fototrae")){if(i>0&&!abierto&&!dentro&&alavista(i)){libera();ult=id;tult=ms();mensaje(id,A_activa,2,CurrentTime);puts("vista");fflush(stdout);}else foto(1);return;}if(!strcmp(c,"trae")&&i>=0&&!abierto){libera();hora=CurrentTime;elige(id);fflush(stdout);return;}if(!strcmp(c,"activa")&&i>=0){sel=i;hora=CurrentTime;if(!abierto){libera();mensaje(id,A_activa,2,0);}else termina(1);}
  else if(!strcmp(c,"cierra"))cierra(i);else if(!strcmp(c,"cancela"))termina(0);else if(!strcmp(c,"abre")&&!abierto)abre(1,0);
  else if(!strcmp(c,"toque")&&!abierto)abre(0,0);else if(!strcmp(c,"foto"))foto(0);else if(!strcmp(c,"fotol"))foto(1);else if(!strcmp(c,"sitios"))sitios();else if(!strcmp(c,"minimiza")&&i>=0){XIconifyWindow(d,id,DefaultScreen(d));XFlush(d);}else if(!strcmp(c,"hd")&&i>=0)grande(i,1);
  else if(!strcmp(c,"foco"))foco(1);else if(!strcmp(c,"suelta"))foco(0);
  else if(!strcmp(c,"cierratodo")){for(int j=0;j<n;j++)cierra(j);termina(0);}}
/* avisa al panel cuando se copia algo (sin leerlo) */
static int xfix;static long long tcopia;static Atom A_porta;
static void miracopia(void){int er;A_porta=XInternAtom(d,"CLIPBOARD",False);if(XFixesQueryExtension(d,&xfix,&er))XFixesSelectSelectionInput(d,root,A_porta,XFixesSetSelectionOwnerNotifyMask);else xfix=-9;}
/* cambiar de escritorio: marca las ventanas con el sentido (1 derecha, 2 izquierda) para que picom las deslice en vez de "minimizarlas" */
static long long tescr,tquita;static int escdst;static Atom A_marca,A_cual,A_cuantos;
static long numero(Atom a){unsigned long k;long*p=(long*)prop(root,a,XA_CARDINAL,&k);long v=-1;if(p){if(k)v=p[0];XFree(p);}return v;}
static void escritorio(int s){if(abierto||tescr)return;long c=numero(A_cual),m=numero(A_cuantos);if(c<0||c+s<0||c+s>=m)return;long v=s>0?1:2;
  for(int i=0;i<n;i++)XChangeProperty(d,mru[i].id,A_marca,XA_CARDINAL,32,PropModeReplace,(unsigned char*)&v,1);XFlush(d);escdst=c+s;tescr=ms()+34;tquita=0;}
/* 1 si alguna ventana visible ocupa el sitio del dock */
static void miratapa(void){int t=0;for(int i=0;i<n&&!t;i++){int a,b;V*v=&mru[i];if(mide(v,&a,&b)&&v->x<SW/2+190&&v->x+v->w>SW/2-190&&v->y+v->h>SH-82&&v->y<SH)t=1;}
  {Window a=activa();unsigned long k=0;Atom*s=a?(Atom*)prop(a,A_estado,XA_ATOM,&k):NULL;if(s){for(unsigned long i=0;i<k;i++)if(s[i]==A_plena)t=2;XFree(s);}} /* 2: la ventana activa esta a pantalla completa */
  if(t!=tapa){tapa=t;printf("tapa %d\n",t);fflush(stdout);}}
/* color de lo que queda justo debajo de la barra de estado: la barra se tine igual, como en la tablet. Sin una ventana de lado a lado, "-" */
static long long ttono;static long tono=-2;
static long color(V*v,Window f,int fy,int prof,Pixmap p){int x0=v->x<0?0:v->x,w=v->x+v->w>SW?SW-x0:v->x+v->w-x0,fila=OY+BARRA+2-fy;XWindowAttributes a;if(!XGetWindowAttributes(d,f,&a)||w<40||fila<0||fila>=a.height||prof<24)return -1;
  if(!toma(p,prof,OX+x0-a.x,fila,w,1))return -1;unsigned*q=(unsigned*)im->data;int cubo[512]={0},m=0;for(int i=4;i<w-4;i+=5){unsigned c=q[i];int k=((c>>21)&7)<<6|((c>>13)&7)<<3|((c>>5)&7);if(++cubo[k]>cubo[m])m=k;}
  long R=0,G=0,B=0,c_=0;for(int i=4;i<w-4;i+=5){unsigned c=q[i];if((((c>>21)&7)<<6|((c>>13)&7)<<3|((c>>5)&7))==(unsigned)m){R+=(c>>16)&255;G+=(c>>8)&255;B+=c&255;c_++;}}
  if(!c_)return -1;return (R/c_)<<16|(G/c_)<<8|(B/c_);}
static void miratono(void){long t=-1;int cubre=0;for(int i=0;i<n;i++){int a,b;V*v=&mru[i];Window f=mide(v,&a,&b);if(!f||v->y>BARRA+3||v->y+v->h<BARRA+60||v->w<SW/3)continue;int todo=v->x<=4&&v->x+v->w>=SW-4;if(!todo&&(v->x>4&&v->x+v->w<SW-4))continue;
    XWindowAttributes fa;if(!XGetWindowAttributes(d,f,&fa))continue;Pixmap p=XCompositeNameWindowPixmap(d,f);if(!p)continue;long c=color(v,f,fa.y,fa.depth,p);XFreePixmap(d,p);if(c<0)continue;if(todo){t=c;cubre=2;break;}if(t<0)t=c;if(++cubre>1)break;}
  if(cubre==1)t=-1;   /* media pantalla sola: la otra mitad es el fondo */
  if(t!=tono){tono=t;if(t<0)puts("tono -");else printf("tono %06lx\n",t);fflush(stdout);}}
static KeyCode kc(KeySym s){return XKeysymToKeycode(d,s);}
/* Agarraderas: el marco mide 1 px y no hay quien lo agarre con el raton. Franjas invisibles de 7 px por fuera de la ventana activa
   (como en Windows); al pulsarlas, xfwm4 redimensiona como siempre. No se dibujan: son ventanas InputOnly. */
#define ASG 7
#define ASC 18
static Window asa[12],asaf,asaw;static int asav;static long long tasa;
static void asas(void){static const unsigned char cur[12]={70,96,138,16,134,134,136,136,14,14,12,12};Window w=activa(),f=0,suya=0;int i=busca(w),a,b;unsigned long k;
  if(!asa[0])for(int j=0;j<12;j++){XSetWindowAttributes s={.override_redirect=True,.event_mask=ButtonPressMask,.cursor=XCreateFontCursor(d,cur[j])};asa[j]=XCreateWindow(d,root,-30,-30,1,1,0,0,InputOnly,CopyFromParent,CWOverrideRedirect|CWEventMask|CWCursor,&s);}
  if(i>=0)suya=mide(&mru[i],&a,&b);
  if(suya&&!tiene(w,A_estado,A_plena)&&!tiene(w,A_estado,A_oculta)&&!(tiene(w,A_estado,XInternAtom(d,"_NET_WM_STATE_MAXIMIZED_VERT",False))&&tiene(w,A_estado,XInternAtom(d,"_NET_WM_STATE_MAXIMIZED_HORZ",False)))
     &&tiene(w,XInternAtom(d,"_NET_WM_ALLOWED_ACTIONS",False),XInternAtom(d,"_NET_WM_ACTION_RESIZE",False)))f=suya;
  if(f){long*g=(long*)prop(w,A_csd,XA_CARDINAL,&k);if(g){if(k==4&&(g[0]|g[1]|g[3]))f=0;XFree(g);}}   /* las que dibujan su propio marco ya traen las suyas */
  asaf=suya;asaw=w;if(!f){if(asav)for(int j=0;j<12;j++)XUnmapWindow(d,asa[j]);asav=0;XFlush(d);return;}
  V*v=&mru[i];int x=v->x,y=v->y,W=v->w,H=v->h,L=x>2,R=x+W<SW-2,T=y>30,B=y+H<SH-2,G=ASG,C=ASC;x+=OX;y+=OY;
  struct{int si,x,y,w,h;}q[12]={{L,x-G,y+C,G+1,H-2*C},{R,x+W-1,y+C,G+1,H-2*C},{T,x+C,y-G,W-2*C,G+1},{B,x+C,y+H-1,W-2*C,G+1},
    {L&&T,x-G,y-G,G+1,G+C},{L&&T,x-G,y-G,G+C,G+1},{R&&T,x+W-1,y-G,G+1,G+C},{R&&T,x+W-C,y-G,G+C,G+1},{R&&B,x+W-1,y+H-C,G+1,G+C},{R&&B,x+W-C,y+H-1,G+C,G+1},{L&&B,x-G,y+H-C,G+1,G+C},{L&&B,x-G,y+H-1,G+C,G+1}};
  for(int j=0;j<12;j++){if(!q[j].si||q[j].w<1||q[j].h<1){XUnmapWindow(d,asa[j]);continue;}XWindowChanges c={.x=q[j].x,.y=q[j].y,.width=q[j].w,.height=q[j].h,.sibling=f,.stack_mode=Above};XConfigureWindow(d,asa[j],CWX|CWY|CWWidth|CWHeight|CWSibling|CWStackMode,&c);XMapWindow(d,asa[j]);}
  asav=1;XFlush(d);}
/* mientras se redimensiona con la mano, la ventana sigue al raton sin animacion: la marca se la quita en picom.conf */
static Window mano;static long long tmano;static void conmano(Window w){if(!w||mano==w)return;long s=1;if(mano)XDeleteProperty(d,mano,XInternAtom(d,"_HYPER_MANO",False));XChangeProperty(d,w,XInternAtom(d,"_HYPER_MANO",False),XA_CARDINAL,32,PropModeReplace,(unsigned char*)&s,1);XFlush(d);mano=w;tmano=0;}
/* tirar de la barra de una ventana maximizada o acoplada: encoge bajo el puntero, sin la animacion (el propio arrastre la cortaba y quedaba un destello).
   La marca se quita en cuanto encoge, para que acoplarla despues en un borde si se anime. El segundo clic de un doble clic no cuenta. */
static Window manof;static int manow;static long long tclic;
static int grandeya(V*v){int a,b;if(!mide(v,&a,&b))return 0;return abs(v->w-SW/2)<=4||(tiene(v->id,A_estado,XInternAtom(d,"_NET_WM_STATE_MAXIMIZED_VERT",False))&&tiene(v->id,A_estado,XInternAtom(d,"_NET_WM_STATE_MAXIMIZED_HORZ",False)));}
static void tira(int j){V*v=&mru[j];if(!grandeya(v))return;XWindowAttributes a;if(!v->df||!XGetWindowAttributes(d,v->df,&a))return;manof=v->df;manow=a.width;conmano(v->id);}
static void enbarra(void){long long h=ms();int doble=h-tclic<450;tclic=h;if(doble)return;Window rr,hijo;int x,y,z;unsigned mm;if(!XQueryPointer(d,root,&rr,&hijo,&x,&y,&z,&z,&mm)||!hijo)return;
  for(int j=0;j<n;j++)if(mru[j].df==hijo&&hijo!=mru[j].id){V*v=&mru[j];XWindowAttributes a;if(XGetWindowAttributes(d,hijo,&a)&&y<a.y+32&&x<a.x+a.width-110&&v->v0>0)tira(j);return;}}
static int deasa(Window w){for(int j=0;j<12;j++)if(asa[j]&&asa[j]==w)return j;return -1;}
static void agarra(XButtonEvent*b){static const unsigned char dir[12]={7,3,1,5,0,0,2,2,4,4,6,6};if(b->button!=1||!asaw)return;long hola=1;conmano(asaw);
  XChangeProperty(d,asaw,XInternAtom(d,"_HYPER_HORA",False),XA_CARDINAL,32,PropModeReplace,(unsigned char*)&hola,1);   /* xfwm4 agarra el raton con la hora del ultimo suceso que vio; sin esto es anterior al clic y X se lo niega */
  XUngrabPointer(d,b->time);XEvent e={0};e.xclient.type=ClientMessage;e.xclient.window=asaw;e.xclient.message_type=XInternAtom(d,"_NET_WM_MOVERESIZE",False);e.xclient.format=32;
  e.xclient.data.l[0]=b->x_root;e.xclient.data.l[1]=b->y_root;e.xclient.data.l[2]=dir[deasa(b->window)];e.xclient.data.l[3]=1;e.xclient.data.l[4]=1;XSendEvent(d,root,False,SubstructureNotifyMask|SubstructureRedirectMask,&e);XFlush(d);}
/* auriculares: el nucleo avisa por el canal de control de la tarjeta de sonido. Sin procesos ni sondeos */
static int fcas=-1,cascos=-1;static int hay(void){struct snd_ctl_elem_value v;memset(&v,0,sizeof v);v.id.iface=SNDRV_CTL_ELEM_IFACE_CARD;strcpy((char*)v.id.name,"Headphone Jack");return ioctl(fcas,SNDRV_CTL_IOCTL_ELEM_READ,&v)<0?-1:v.value.integer.value[0]!=0;}
static void oyecascos(void){for(int k=0;k<4;k++){char f[40];snprintf(f,40,"/dev/snd/controlC%d",k);fcas=open(f,O_RDONLY|O_NONBLOCK|O_CLOEXEC);if(fcas<0)continue;int si=1;if((cascos=hay())>=0&&ioctl(fcas,SNDRV_CTL_IOCTL_SUBSCRIBE_EVENTS,&si)>=0)return;close(fcas);fcas=-1;}}
static void leecascos(void){struct snd_ctl_event e[16];ssize_t k;while((k=read(fcas,e,sizeof e))>0);if(k<0&&errno!=EAGAIN&&errno!=EINTR){close(fcas);fcas=-1;return;}int c=hay();if(c>=0&&c!=cascos){cascos=c;printf("cascos%d\n",c);fflush(stdout);}}
int main(int nv,char**va){if(nv>4){OX=atoi(va[1]);OY=atoi(va[2]);SW=atoi(va[3]);SH=atoi(va[4]);}d=XOpenDisplay(NULL);if(!d)return 1;root=DefaultRootWindow(d);XSetErrorHandler(mudo);prepara();const char*r=getenv("XDG_RUNTIME_DIR");snprintf(dir,256,"%s/hyperos",r?r:"/tmp");mkdir(dir,0700);
#define A(v,s) v=XInternAtom(d,s,False)
  A(A_marca,"_HYPER_ESCRITORIO");A(A_cual,"_NET_CURRENT_DESKTOP");A(A_cuantos,"_NET_NUMBER_OF_DESKTOPS");A(A_lista,"_NET_CLIENT_LIST");A(A_activa,"_NET_ACTIVE_WINDOW");A(A_nombre,"_NET_WM_NAME");A(A_utf8,"UTF8_STRING");A(A_estado,"_NET_WM_STATE");A(A_salta,"_NET_WM_STATE_SKIP_TASKBAR");A(A_oculta,"_NET_WM_STATE_HIDDEN");A(A_plena,"_NET_WM_STATE_FULLSCREEN");A(A_tipo,"_NET_WM_WINDOW_TYPE");A(A_dock,"_NET_WM_WINDOW_TYPE_DOCK");A(A_escr,"_NET_WM_WINDOW_TYPE_DESKTOP");A(A_cerrar,"_NET_CLOSE_WINDOW");A(A_csd,"_GTK_FRAME_EXTENTS");
  kTab=kc(XK_Tab);kAltL=kc(XK_Alt_L);kAltR=kc(XK_Meta_L);if(!kAltR)kAltR=kAltL;kSupL=kc(XK_Super_L);kSupR=kc(XK_Super_R);if(!kSupR)kSupR=kSupL;kEsc=kc(XK_Escape);kRet=kc(XK_Return);kIzq=kc(XK_Left);kDer=kc(XK_Right);kArr=kc(XK_Up);kAba=kc(XK_Down);kSup=kc(XK_Delete);kQ=kc(XK_q);kA=kc(XK_a);kCtl=kc(XK_Control_L);kCtr=kc(XK_Control_R);
  unsigned ex[]={0,LockMask,Mod2Mask,LockMask|Mod2Mask};for(int i=0;i<4;i++){XGrabKey(d,kTab,Mod1Mask|ex[i],root,False,GrabModeAsync,GrabModeAsync);XGrabKey(d,kTab,Mod1Mask|ShiftMask|ex[i],root,False,GrabModeAsync,GrabModeAsync);XGrabKey(d,kTab,Mod4Mask|ex[i],root,False,GrabModeAsync,GrabModeAsync);XGrabKey(d,kA,Mod4Mask|ex[i],root,False,GrabModeAsync,GrabModeAsync);}
  int ev,er,ma=2,mi=1;if(XQueryExtension(d,"XInputExtension",&xi,&ev,&er)&&XIQueryVersion(d,&ma,&mi)==Success){unsigned char m[4]={0};XISetMask(m,XI_RawKeyPress);XISetMask(m,XI_RawKeyRelease);XISetMask(m,XI_RawButtonPress);XISetMask(m,XI_RawButtonRelease);XIEventMask em={XIAllMasterDevices,sizeof m,m};XISelectEvents(d,root,&em,1);}
  XSelectInput(d,root,PropertyChangeMask|SubstructureNotifyMask);sincroniza();Window ant=activa();alfrente(ant);for(int i=0;i<n;i++)captura(i,0);puts("listo");lista("lista");fflush(stdout);tcap=ms()+15000;tasa=ms()+300;miracopia();int erd;if(!XDamageQueryExtension(d,&evd,&erd))return 1;int solo=0;char buf[512];size_t bl=0;
  oyecascos();int xkbe=-1,xkbo,xkba=XkbMajorVersion,xkbi=XkbMinorVersion,mayus=0;Atom acaps=XInternAtom(d,"Caps Lock",False);if(XkbQueryExtension(d,&xkbo,&xkbe,&(int){0},&xkba,&xkbi)){XkbSelectEventDetails(d,XkbUseCoreKbd,XkbIndicatorStateNotify,XkbAllIndicatorsMask,XkbAllIndicatorsMask);Bool q=False;XkbGetNamedIndicator(d,acaps,NULL,&q,NULL,NULL);mayus=q;}else xkbe=-1;
  for(;;){while(XPending(d)){XEvent e;XNextEvent(d,&e);
      if(e.type==xkbe){if(((XkbEvent*)&e)->any.xkb_type==XkbIndicatorStateNotify){Bool q=False;XkbGetNamedIndicator(d,acaps,NULL,&q,NULL,NULL);if(q!=mayus){mayus=q;printf("mayus%d\n",q?1:0);fflush(stdout);}}continue;}   /* Bloq Mayus: solo avisa cuando cambia */
      if(e.type==ButtonPress&&deasa(e.xbutton.window)>=0){agarra(&e.xbutton);continue;}
      if(e.type==CreateNotify&&(dentro||ms()-tve0<800)&&!abierto&&!e.xcreatewindow.override_redirect)nvcrea(e.xcreatewindow.window);
      if(e.type==DestroyNotify&&nnv)nvborra(e.xdestroywindow.window);
      if((e.type==ConfigureNotify&&deasa(e.xconfigure.window)>=0)||(e.type==MapNotify&&deasa(e.xmap.window)>=0)||(e.type==UnmapNotify&&deasa(e.xunmap.window)>=0)||(e.type==CreateNotify&&e.xcreatewindow.width==1))continue;
      if(e.type==ClientMessage&&e.xclient.message_type==XInternAtom(d,"_NET_WM_MOVERESIZE",False)&&e.xclient.data.l[2]>=0&&e.xclient.data.l[2]<=8){int j=busca(e.xclient.window);if(e.xclient.data.l[2]<8)conmano(e.xclient.window);else if(j>=0)tira(j);continue;}
      if(manof&&e.type==ConfigureNotify&&e.xconfigure.window==manof&&e.xconfigure.width!=manow){manof=0;tmano=ms()+70;}   /* tambien las que dibujan su marco */
      if(asaf&&((e.type==ConfigureNotify&&e.xconfigure.window==asaf)||(e.type==UnmapNotify&&e.xunmap.window==asaf)))tasa=ms()+90;
      if(e.type==DestroyNotify)for(int i=0;i<n;i++)if(mru[i].df==e.xdestroywindow.window){mru[i].df=0;mru[i].da=0;}
      if(!ttapa&&(e.type==ConfigureNotify||e.type==MapNotify||e.type==UnmapNotify||e.type==DestroyNotify))ttapa=ms()+90;
      if(e.type==evd+XDamageNotify&&nnv&&nvpinta((XDamageNotifyEvent*)&e))continue;
      if(e.type==evd+XDamageNotify){for(int i=0;i<n;i++)if(mru[i].da==((XDamageNotifyEvent*)&e)->damage)mru[i].sm=mru[i].sh=1;continue;}
      if(e.type==xfix+XFixesSelectionNotify){if(((XFixesSelectionNotifyEvent*)&e)->owner)tcopia=ms()+150;continue;}
      if(e.type==KeyRelease){ksolt=e.xkey.keycode;tsolt=e.xkey.time;}
      if((e.type==KeyPress||e.type==KeyRelease)&&(pend||espera_)){
        if(e.xkey.serial<serie)continue;
        KeyCode k=e.xkey.keycode;if(e.type==KeyRelease||k==kAltL||k==kAltR)XAllowEvents(d,SyncKeyboard,CurrentTime);   /* puede ser otro Alt+Tab: se espera a ver que sigue */
        else if(k==kTab&&(e.xkey.state&Mod1Mask)){if(k==ksolt&&e.xkey.time-tsolt<=1)XAllowEvents(d,SyncKeyboard,CurrentTime);else tecla(&e.xkey);}
        else{retenida=1;lleva();}
        XFlush(d);continue;}
      if(e.type==KeyPress)tecla(&e.xkey);
      else if(e.type==KeyRelease&&abierto&&!fijo&&(e.xkey.keycode==kAltL||e.xkey.keycode==kAltR)){hora=e.xkey.time;termina(1);}
      else if(e.type==PropertyNotify&&e.xproperty.atom==A_activa){tasa=ms()+130;if(!ttapa)ttapa=ms()+90;Window w=activa();if(espera_&&w==ult){espera_=0;devuelve();tpuesta=ms()+34+crece;crece=0;}if(!w&&ant){ant=0;tlista=ms()+120;}   /* nada activo: se ha minimizado la ultima */
        if(w&&w!=ant){int a=n;sincroniza();if(n>a&&!abierto){tnueva=mru[n-1].id;tn0=ms();if(dentro)tlista=tn0+16;}   /* a veces se activa antes de salir en la lista */
          if(busca(w)>=0){if(!abierto)alfrente(w);ant=w;tcap=ms()+900;thd=ms()+1300;if(!(dentro&&tnueva))tlista=ms()+120;}}}
      else if(e.type==PropertyNotify&&e.xproperty.atom==A_lista){int a=n;Window s=sel<n&&sel>=0?mru[sel].id:0;sincroniza();if(!abierto){tlista=ms()+120;if(n>a){tnueva=mru[n-1].id;tn0=ms();}if(dentro&&tnueva)tlista=ms()+16;}if(abierto&&n!=a){int j=busca(s);sel=j>=0?j:sel>=n?n-1:sel;if(n<1){sel=0;termina(0);}else lista("lista");}}
      else if(e.type==GenericEvent&&e.xcookie.extension==xi&&XGetEventData(d,&e.xcookie)){XIRawEvent*q=e.xcookie.data;if(e.xcookie.evtype==XI_RawButtonPress&&q->detail<4&&vigilando){Window rr,hh;int rx,ry,wx,wy;unsigned mm;if(XQueryPointer(d,root,&rr,&hh,&rx,&ry,&wx,&wy,&mm)){printf("toque %d %d\n",rx-OX,ry-OY);fflush(stdout);}}
        if(e.xcookie.evtype==XI_RawButtonPress&&q->detail==1&&!abierto&&!dentro)enbarra();
        if(e.xcookie.evtype==XI_RawButtonPress&&q->detail==3&&abajo(kSupL,kSupR)){Window rr,hijo;int x,y;unsigned mm;if(XQueryPointer(d,root,&rr,&hijo,&x,&y,&x,&y,&mm)&&hijo)for(int j=0;j<n;j++)if(mru[j].df==hijo)conmano(mru[j].id);}
        if(e.xcookie.evtype==XI_RawButtonRelease){manof=0;if(mano)tmano=ms()+90;if(q->detail==1&&!abierto&&!dentro)tsuelta=ms()+160;XFreeEventData(d,&e.xcookie);continue;}int s=(e.xcookie.evtype!=XI_RawButtonPress)&&(q->detail==kSupL||q->detail==kSupR);
        if(e.xcookie.evtype==XI_RawKeyRelease){if(s&&solo&&!abierto){puts("super");fflush(stdout);}if(s)solo=0;}else{solo=s;if(e.xcookie.evtype==XI_RawKeyPress&&(q->detail==kIzq||q->detail==kDer)&&!abierto&&!dentro&&abajo(kSupL,kSupR)&&!abajo(kCtl,kCtr)){tmitad=ms()+560;if(n)mru[0].ml=-1;}else if(q->detail!=kSupL&&q->detail!=kSupR)tmitad=0;}XFreeEventData(d,&e.xcookie);}}
    long long f=tcap;if(tmini&&tmini<f)f=tmini;if(tlista&&tlista<f)f=tlista;if(ttapa&&ttapa<f)f=ttapa;if(ttono&&ttono<f)f=ttono;if(tescr&&tescr<f)f=tescr;if(tquita&&tquita<f)f=tquita;if(tcopia&&tcopia<f)f=tcopia;if(tsel&&tsel<f)f=tsel;if(thd&&thd<f)f=thd;if(tpend&&tpend<f)f=tpend;if(tpuesta&&tpuesta<f)f=tpuesta;if(tmitad&&tmitad<f)f=tmitad;if(tlado&&tlado<f)f=tlado;if(tsuelta&&tsuelta<f)f=tsuelta;if(tasa&&tasa<f)f=tasa;if(tmano&&tmano<f)f=tmano;if(tve&&tve<f)f=tve;f-=ms();struct pollfd p[3]={{ConnectionNumber(d),POLLIN,0},{0,POLLIN,0},{fcas,POLLIN,0}};poll(p,3,f<0?0:(int)f);long long h=ms();if(fcas>=0&&p[2].revents)leecascos();
    if(tmitad&&h>=tmitad){tmitad=0;mitad();}
    if(tve&&h>=tve)ve();
    if(tsuelta&&h>=tsuelta){tsuelta=0;suelta();}
    if(tasa&&h>=tasa){tasa=0;asas();}
    if(tmano&&h>=tmano){tmano=0;XDeleteProperty(d,mano,XInternAtom(d,"_HYPER_MANO",False));mano=0;XFlush(d);}
    if(tlado&&h>=tlado){tlado=0;int i=busca(wlado);if(i>=0&&captura(i,1)>0){printf("sitio %lx %d %d %d %d\nhd %lx %d\n",wlado,mru[i].x,mru[i].y,mru[i].w,mru[i].h,wlado,mru[i].hd);captura(i,0);}pareja();puesta();}
    if(tpend&&h>=tpend)lleva();if(tpuesta&&h>=tpuesta){if(espera_){espera_=0;devuelve();}puesta();}
    if(tcopia&&h>=tcopia){tcopia=0;puts("copia");fflush(stdout);}
    if(tescr&&h>=tescr){tescr=0;mensaje(root,A_cual,escdst,CurrentTime);tquita=h+800;}
    if(tquita&&h>=tquita){tquita=0;for(int i=0;i<n;i++)XDeleteProperty(d,mru[i].id,A_marca);XFlush(d);}
    if(ttapa&&h>=ttapa){ttapa=0;if(!abierto){miratapa();miratono();ttono=h+520;}else ttapa=h+250;}   /* a los 90 ms una ventana nueva puede no haber pintado: se mira otra vez */
    if(ttono&&h>=ttono){ttono=0;if(!abierto&&!dentro)miratono();else ttono=h+600;}
    /* con Alt+Tab abierto se refrescan las miniaturas de una en una, sin parar la pantalla */
    if(tmini&&h>=tmini){tmini=0;if(abierto&&imini<n){int k=captura(imini,2);if(k<0)tmini=ms()+180;else{if(k)printf("mini %lx %d\n",mru[imini].id,mru[imini].ver);fflush(stdout);if(++imini<n)tmini=ms()+34;}}}
    /* la elegida, ya quieta: su captura grande queda lista para cuando se suelte */
    if(tsel&&h>=tsel){tsel=0;if(abierto&&sel>=0&&sel<n){if(tmini)tsel=ms()+120;else grande(sel,0);}}
    /* en reposo: la ventana anterior, que es a la que se vuelve casi siempre con Alt+Tab */
    if(thd&&h>=thd){thd=0;if(dentro||abierto)thd=h+900;else if(n>1){int a=busca(activa())==0?1:0,k=1;if(mru[a].sm){k=captura(a,2);if(k>0)printf("mini %lx %d\n",mru[a].id,mru[a].ver);}if(k>=0)grande(a,0);if(mru[a].sh&&mru[a].hd==0&&k<0)thd=ms()+1200;fflush(stdout);}}
    if(tlista&&h>=tlista){tlista=0;int falta=tnueva&&dentro&&!abierto&&busca(tnueva)>=0?nvfalta(tnueva):0;if(falta)tlista=h+falta;else if(!abierto){if(tnueva){int i=busca(tnueva);tnueva=0;if(i>=0){captura(i,0);if(captura(i,1))printf("nueva %lx %d %d\n",mru[i].id,mru[i].hd,(int)(ms()-tn0));}if(nnv){nvborra(0);nnv=0;}}lista("lista");}}
    if(h>=tcap){int i=busca(activa());tcap=h+15000;if(!abierto&&!dentro)miratono();if(dentro||abierto)tcap=h+1500;else if(i>=0&&mru[i].sm){int k=captura(i,2);if(k>0){printf("mini %lx %d\n",mru[i].id,mru[i].ver);fflush(stdout);}else if(k<0)tcap=h+1500;}}
    if(p[1].revents&(POLLIN|POLLHUP)){ssize_t k=read(0,buf+bl,sizeof buf-1-bl);if(k<=0)return 0;bl+=k;buf[bl]=0;char*s=buf,*nl;while((nl=strchr(s,'\n'))){*nl=0;orden(s);s=nl+1;}bl=strlen(s);memmove(buf,s,bl+1);if(bl>400)bl=0;}}
}
