/* Reloj de la pantalla bloqueada, estilo HyperOS (hora grande a la izquierda sobre negro). Lo dibuja en la ventana que le da xfce4-screensaver.
   Compilar: gcc -O2 -o hyper-reloj hyper-reloj.c $(pkg-config --cflags --libs cairo-xlib x11) -lm */
#include <X11/Xlib.h>
#include <cairo-xlib.h>
#include <locale.h>
#include <math.h>
#include <poll.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include <time.h>
#include <signal.h>
#include <unistd.h>
static Display *d; static Window w; static int an, al;
static int calla(Display *x, XErrorEvent *e) { return 0; }
static int adios(Display *x) { _exit(0); }
static void pinta(double a) {
  time_t t = time(0); struct tm m; localtime_r(&t, &m); char h[8], f[80]; strftime(h, 8, "%H:%M", &m); strftime(f, 80, "%A, %-d de %B", &m);
  double e = al / 768.0; int W = 620 * e, H = 190 * e; if (W < 40) return;
  cairo_surface_t *s = cairo_xlib_surface_create(d, w, DefaultVisual(d, DefaultScreen(d)), an, al); cairo_t *c = cairo_create(s);
  cairo_rectangle(c, 0, 100 * e, W, H); cairo_clip(c); cairo_push_group_with_content(c, CAIRO_CONTENT_COLOR); cairo_set_source_rgb(c, 0, 0, 0); cairo_paint(c);
  cairo_select_font_face(c, "MiSans Latin Normal", 0, 0); cairo_set_font_size(c, 78 * e); cairo_set_source_rgb(c, a, a, a); cairo_move_to(c, 62 * e, 200 * e); cairo_show_text(c, h);
  cairo_select_font_face(c, "MiSans Latin", 0, 0); cairo_set_font_size(c, 18 * e); cairo_set_source_rgb(c, .62 * a, .62 * a, .64 * a); cairo_move_to(c, 67 * e, 238 * e); cairo_show_text(c, f);
  cairo_pop_group_to_source(c); cairo_paint(c); cairo_destroy(c); cairo_surface_destroy(s); XFlush(d);
}
static void mide(void) { XWindowAttributes a; if (XGetWindowAttributes(d, w, &a)) { an = a.width; al = a.height; } }
int main(int n, char **v) {
  const char *o = n > 1 ? v[1] : getenv("XSCREENSAVER_WINDOW"); setlocale(LC_ALL, ""); signal(SIGPIPE, SIG_DFL);
  if (!o || !(w = strtoul(o, 0, 0)) || !(d = XOpenDisplay(0))) return 1;
  XSetErrorHandler(calla); XSetIOErrorHandler(adios); XSelectInput(d, w, ExposureMask | StructureNotifyMask); mide(); if (!an) return 1; XSetWindowBackground(d, w, BlackPixel(d, DefaultScreen(d))); XClearWindow(d, w);
  for (int i = 1; i <= 28; i++) { double x = i / 28.0; pinta(x * x * (3 - 2 * x)); poll(0, 0, 16); }   /* entra con un fundido corto */
  for (;;) {
    while (XPending(d)) { XEvent e; XNextEvent(d, &e); if (e.type == DestroyNotify) return 0; if (e.type == ConfigureNotify) { mide(); XClearWindow(d, w); } if (e.type == Expose || e.type == ConfigureNotify) pinta(1); }
    struct timespec t; clock_gettime(CLOCK_REALTIME, &t); int f = 60000 - (t.tv_sec % 60) * 1000 - t.tv_nsec / 1000000 + 20; struct pollfd p = {ConnectionNumber(d), POLLIN, 0};
    if (poll(&p, 1, f) == 0) pinta(1);
    if (p.revents & (POLLHUP | POLLERR)) return 0;
  }
}
