/* Reloj de la pantalla bloqueada, estilo HyperOS (hora grande a la izquierda sobre negro). Lo dibuja en la ventana que le da xfce4-screensaver.
   Compilar: gcc -O2 -o hyper-reloj hyper-reloj.c $(pkg-config --cflags --libs cairo-xlib x11) -lm */
#include <X11/Xlib.h>
#include <cairo-xlib.h>
#include <dirent.h>
#include <locale.h>
#include <math.h>
#include <poll.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include <time.h>
#include <signal.h>
#include <unistd.h>
#include <pwd.h>
#include <sys/wait.h>
static Display *d; static Window w; static int an, al;
static int calla(Display *x, XErrorEvent *e) { return 0; }
static int adios(Display *x) { _exit(0); }
static int lee(const char *f, char *o, int n) { FILE *a = fopen(f, "r"); if (!a) return 0; int r = fgets(o, n, a) != 0; fclose(a); if (r) o[strcspn(o, "\n")] = 0; return r; }
static int nivel, carga, red, h24;
static void mira(void) {   /* bateria, corriente y Wi-Fi, sin programas de por medio */
  char r[300], t[64]; struct dirent *x; DIR *q; nivel = -1; carga = red = h24 = 0;
  /* 12 h sin "p. m.", como la tablet, salvo que en Ajustes se pida de 24 */
  { const char *c = getenv("HOME"); if (!c) { struct passwd *p = getpwuid(getuid()); c = p ? p->pw_dir : 0; } snprintf(r, 300, "%.200s/.config/hyper-ajustes/recuerdos.ini", c ? c : ""); FILE *a = fopen(r, "r"); if (a) { while (fgets(t, 64, a)) if (!strncmp(t, "reloj=24", 8)) h24 = 1; fclose(a); } }
  if ((q = opendir("/sys/class/power_supply"))) { while ((x = readdir(q))) { if (x->d_name[0] == '.') continue; snprintf(r, 300, "/sys/class/power_supply/%.200s/type", x->d_name); if (!lee(r, t, 64)) continue;
      if (!strcmp(t, "Battery") && nivel < 0) { snprintf(r, 300, "/sys/class/power_supply/%.200s/capacity", x->d_name); if (lee(r, t, 64)) nivel = atoi(t); } else if (!strcmp(t, "Mains")) { snprintf(r, 300, "/sys/class/power_supply/%.200s/online", x->d_name); if (lee(r, t, 64) && t[0] == '1') carga = 1; } } closedir(q); }
  if ((q = opendir("/sys/class/net"))) { while ((x = readdir(q))) { if (x->d_name[0] == '.') continue; snprintf(r, 300, "/sys/class/net/%.200s/wireless", x->d_name); if (access(r, F_OK)) continue; snprintf(r, 300, "/sys/class/net/%.200s/operstate", x->d_name); if (lee(r, t, 64) && !strcmp(t, "up")) red = 1; } closedir(q); }
}
static void pild(cairo_t *c, double x, double y, double w, double h, double r) { cairo_new_sub_path(c); cairo_arc(c, x + w - r, y + r, r, -M_PI / 2, 0); cairo_arc(c, x + w - r, y + h - r, r, 0, M_PI / 2); cairo_arc(c, x + r, y + h - r, r, M_PI / 2, M_PI); cairo_arc(c, x + r, y + r, r, M_PI, 1.5 * M_PI); cairo_close_path(c); }
static void gris(cairo_t *c, double v, double a) { cairo_set_source_rgb(c, v * a, v * a, v * a); }
static cairo_t *abre(cairo_surface_t *s, double x, double y, double w, double h) { cairo_t *c = cairo_create(s); cairo_rectangle(c, x, y, w, h); cairo_clip(c); cairo_push_group_with_content(c, CAIRO_CONTENT_COLOR); cairo_set_source_rgb(c, 0, 0, 0); cairo_paint(c); return c; }
static void cierra(cairo_t *c) { cairo_pop_group_to_source(c); cairo_paint(c); cairo_destroy(c); }
/* Mismas medidas que hyper-entrada (el inicio de sesion): hora a la izquierda, carita arriba en el centro y estado a la derecha */
static void pinta(double a) {
  time_t t = time(0); struct tm m; localtime_r(&t, &m); char h[8]; strftime(h, 8, h24 ? "%H:%M" : "%-I:%M", &m); double e = al / 768.0; if (620 * e < 40) return; if (e < .8) e = .8;
  cairo_surface_t *s = cairo_xlib_surface_create(d, w, DefaultVisual(d, DefaultScreen(d)), an, al);
  cairo_t *c = abre(s, 0, 100 * e, 620 * e, 190 * e); cairo_select_font_face(c, "MiSans Latin Normal", 0, 0); cairo_set_font_size(c, round(78 * e)); gris(c, .95, a); cairo_move_to(c, round(62 * e), round(200 * e)); cairo_show_text(c, h); cierra(c);
  double l = round(28 * e), x = round((an - l) / 2), y = round(36 * e); c = abre(s, x - 2, y - 2, l + 4, l + 4);   /* carita */
  cairo_translate(c, x + l / 2, y + l / 2); cairo_scale(c, l / 2, l / 2); gris(c, .785, a); cairo_set_line_cap(c, CAIRO_LINE_CAP_ROUND); double g = 2 * fmax(2, l * .066) / l; cairo_set_line_width(c, g); cairo_arc(c, 0, 0, 1 - g / 2 - 1 / l, 0, 2 * M_PI); cairo_stroke(c);
  cairo_set_line_width(c, .19); for (int i = -1; i < 2; i += 2) { cairo_move_to(c, i * .31, -.235); cairo_line_to(c, i * .31, -.025); } cairo_stroke(c); cairo_set_line_width(c, .11); cairo_move_to(c, -.24, .24); cairo_curve_to(c, -.08, .387, .08, .387, .24, .24); cairo_stroke(c); cierra(c);
  double r = an - round(24 * e); c = abre(s, r - 70, 4, 74, 26);   /* estado; la bateria, solo mientras se gasta */
  if (carga) nivel = -1;
  if (nivel >= 0) { x = r - 30; y = 11; char b[8]; cairo_text_extents_t z; snprintf(b, 8, "%d", nivel); pild(c, x, y, 27, 15, 5); gris(c, .42, a); cairo_fill(c); cairo_save(c); cairo_rectangle(c, x, y, round(27 * fmax(.08, nivel / 100.)), 15); cairo_clip(c); pild(c, x, y, 27, 15, 5);
    if (carga) cairo_set_source_rgb(c, .204 * a, .78 * a, .349 * a); else if (nivel <= 20) cairo_set_source_rgb(c, .98 * a, .22 * a, .18 * a); else gris(c, .927, a); cairo_fill(c); cairo_restore(c); pild(c, x + 28, y + 5, 2, 5, 1); gris(c, nivel > 97 ? .927 : .42, a); cairo_fill(c);
    cairo_select_font_face(c, "MiSans Latin", 0, CAIRO_FONT_WEIGHT_BOLD); cairo_set_font_size(c, 11); cairo_text_extents(c, b, &z); gris(c, .04, a); cairo_move_to(c, round(x + 13.5 - z.x_advance / 2), y + 11.5); cairo_show_text(c, b); }
  if (red) { x = r - (nivel >= 0 ? 48.5 : 10); y = 24.5; gris(c, .927, a); cairo_set_line_cap(c, CAIRO_LINE_CAP_BUTT); cairo_set_line_width(c, 2.1); for (int i = 1; i < 3; i++) { cairo_new_sub_path(c); cairo_arc(c, x, y, 1.6 + 4.6 * i, -M_PI * .75, -M_PI * .25); } cairo_stroke(c); cairo_arc(c, x, y - 1.2, 1.9, 0, 2 * M_PI); cairo_fill(c); }
  cierra(c); cairo_surface_destroy(s); XFlush(d);
}
static void mide(void) { XWindowAttributes a; if (XGetWindowAttributes(d, w, &a)) { an = a.width; al = a.height; } }
/* Pide al bloqueador que abra ya su cuadro (hyper-bloqueo, la misma pantalla del inicio de sesion), asi no hay salto al tocar una tecla.
   Solo si el bloqueo es inmediato: sin candado, esto cerraria el salvapantallas. Sale en segundo plano y no se espera por el */
static void llama(void) {
  if (access("/usr/local/lib/hyper-bloqueo/hyper-bloqueo", X_OK)) return;
  pid_t p = fork(); if (p) { if (p > 0) waitpid(p, 0, 0); return; }
  setsid(); if (fork()) _exit(0);
  execl("/bin/sh", "sh", "-c", "q() { v=$(xfconf-query -c xfce4-screensaver -p $1 2>/dev/null) || v=$2; [ \"$v\" = $2 ]; }; q /lock/enabled true && q /lock/saver-activation/enabled true && q /lock/saver-activation/delay 0 || exit 0\n"
    "for i in 1 2 3 4; do dbus-send --session --type=method_call --dest=org.xfce.ScreenSaver /org/xfce/ScreenSaver org.xfce.ScreenSaver.SimulateUserActivity; sleep .3; done", (char *)0); _exit(1);
}
static int seve(void) { XWindowAttributes a; return XGetWindowAttributes(d, w, &a) && a.map_state == IsViewable; }
int main(int n, char **v) {
  const char *o = n > 1 ? v[1] : getenv("XSCREENSAVER_WINDOW"); setlocale(LC_ALL, ""); signal(SIGPIPE, SIG_DFL);
  if (!o || !(w = strtoul(o, 0, 0)) || !(d = XOpenDisplay(0))) return 1;
  XSetErrorHandler(calla); XSetIOErrorHandler(adios); XSelectInput(d, w, ExposureMask | StructureNotifyMask); mide(); if (!an) return 1; XSetWindowBackground(d, w, BlackPixel(d, DefaultScreen(d))); XClearWindow(d, w); mira();
  if (seve()) { llama(); for (int i = 0; i < 30 && seve(); i++) poll(0, 0, 60); }   /* si el cuadro no llega en 1,8 s, se ve este reloj */
  if (seve()) for (int i = 1; i <= 28; i++) { double x = i / 28.0; pinta(x * x * (3 - 2 * x)); poll(0, 0, 16); }   /* entra con un fundido corto */
  for (;;) {
    while (XPending(d)) { XEvent e; XNextEvent(d, &e); if (e.type == DestroyNotify) return 0; if (e.type == ConfigureNotify) { mide(); XClearWindow(d, w); } if (e.type == Expose || e.type == ConfigureNotify) pinta(1); }
    struct timespec t; clock_gettime(CLOCK_REALTIME, &t); int f = 60000 - (t.tv_sec % 60) * 1000 - t.tv_nsec / 1000000 + 20; struct pollfd p = {ConnectionNumber(d), POLLIN, 0};
    if (poll(&p, 1, f) == 0) { mira(); pinta(1); }
    if (p.revents & (POLLHUP | POLLERR)) return 0;
  }
}
