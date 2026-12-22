/* pixeles: revisa y trata de reactivar píxeles de la pantalla.
     pixeles              colores lisos para ver el fallo; un clic encima de la línea empieza a tratarla
     pixeles X [minutos]  trata directamente la franja centrada en la columna X (20 minutos si no se dice)
     pixeles reinicia     apaga el panel 4 segundos y lo vuelve a encender
   La franja mide 24 px a propósito: el parpadeo ocupa poca superficie. Se quita con un clic encima, o sola al acabar.
   Compilar: gcc -O2 -Wall -Wextra -o ~/.local/bin/pixeles pixeles.c $(pkg-config --cflags --libs cairo-xlib xext x11) */
#include <X11/Xlib.h>
#include <X11/Xutil.h>
#include <X11/cursorfont.h>
#include <X11/keysym.h>
#include <X11/extensions/dpms.h>
#include <cairo-xlib.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#define ANCHO 24
static volatile sig_atomic_t fin;
static void acaba(int s) { (void)s; fin = 1; }
static double ahora(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec + t.tv_nsec / 1e9; }
static Window ventana(Display *d, int x, int y, int w, int h, unsigned long color, long mascara) {
    XSetWindowAttributes a = {.override_redirect = True, .background_pixel = color, .event_mask = mascara};
    Window v = XCreateWindow(d, DefaultRootWindow(d), x, y, w, h, 0, CopyFromParent, InputOutput, CopyFromParent, CWOverrideRedirect | CWBackPixel | CWEventMask, &a);
    XStoreName(d, v, "pixeles"); XMapRaised(d, v); return v;
}
static int reinicia(Display *d) {
    int a, b; CARD16 nivel; BOOL puesto;
    if (!DPMSQueryExtension(d, &a, &b) || !DPMSCapable(d)) { puts("Esta pantalla no se puede apagar desde aquí."); return 1; }
    DPMSInfo(d, &nivel, &puesto); if (!puesto) DPMSEnable(d);
    DPMSForceLevel(d, DPMSModeOff); XSync(d, False); sleep(4);
    DPMSForceLevel(d, DPMSModeOn); XSync(d, False); if (!puesto) DPMSDisable(d);
    XSync(d, False); puts("Panel reiniciado."); return 0;
}
static int trata(Display *d, int col, double minutos) {
    static const unsigned long c[] = {0xff0000, 0x00ff00, 0x0000ff, 0xffffff, 0x000000};
    int W = DisplayWidth(d, DefaultScreen(d)), H = DisplayHeight(d, DefaultScreen(d)), x = col - ANCHO / 2;
    if (x < 0) x = 0;
    if (x > W - ANCHO) x = W - ANCHO;
    printf("Tratando la franja %d-%d durante %g minutos. Un clic encima la quita.\n", x, x + ANCHO - 1, minutos); fflush(stdout);
    Window v = ventana(d, x, 0, ANCHO, H, 0, ButtonPressMask); double hasta = ahora() + minutos * 60;
    for (unsigned n = 0; !fin && ahora() < hasta; n++) {
        while (XPending(d)) { XEvent e; XNextEvent(d, &e); if (e.type == ButtonPress) fin = 1; }
        XSetWindowBackground(d, v, c[n % 5]); XClearWindow(d, v); if (n % 60 == 0) XRaiseWindow(d, v);
        XFlush(d); usleep(16667);
    }
    XDestroyWindow(d, v); XSync(d, False); puts("Terminado. Compara la línea con: pixeles"); return 0;
}
static void letrero(Display *d, Window v, int H, int claro, int col) {
    cairo_surface_t *s = cairo_xlib_surface_create(d, v, DefaultVisual(d, DefaultScreen(d)), 560, H); cairo_t *c = cairo_create(s);
    static const char *t[] = {"Busca la línea en la parte derecha", "Espacio: siguiente color", "Clic encima de la línea: empezar a tratarla", "Esc: salir"};
    double g = claro ? 0 : 1; cairo_set_source_rgb(c, g, g, g); cairo_select_font_face(c, "sans-serif", 0, 0);
    for (int i = 0; i < 4; i++) { cairo_set_font_size(c, i ? 17 : 24); cairo_move_to(c, 48, H / 2 - 50 + i * 34); cairo_show_text(c, t[i]); }
    char b[40]; snprintf(b, sizeof b, "Columna %d", col); cairo_move_to(c, 48, H / 2 + 100); cairo_show_text(c, b);
    cairo_destroy(c); cairo_surface_destroy(s);
}
static int prueba(Display *d) {
    static const unsigned long c[] = {0xffffff, 0xff0000, 0x00ff00, 0x0000ff, 0x808080, 0x000000}; static const int claro[] = {1, 0, 1, 0, 0, 0};
    int W = DisplayWidth(d, DefaultScreen(d)), H = DisplayHeight(d, DefaultScreen(d)), n = 0, col = -1, x = 0;
    Window v = ventana(d, 0, 0, W, H, c[0], ExposureMask | ButtonPressMask | KeyPressMask | PointerMotionMask);
    XDefineCursor(d, v, XCreateFontCursor(d, XC_crosshair)); XSync(d, False);
    if (XGrabKeyboard(d, v, True, GrabModeAsync, GrabModeAsync, CurrentTime) != GrabSuccess) { XDestroyWindow(d, v); puts("Otra ventana tiene el teclado; cierra los menús y repite."); return 1; }
    double hasta = ahora() + 300;   /* por si se queda abierta */
    while (!fin && col < 0 && ahora() < hasta) {
        int pinta = 0; if (!XPending(d)) { usleep(15000); continue; }
        while (XPending(d)) {
            XEvent e; XNextEvent(d, &e);
            if (e.type == Expose) pinta = 1;
            else if (e.type == MotionNotify) { x = e.xmotion.x_root; pinta = 1; }
            else if (e.type == ButtonPress && e.xbutton.button == 1) col = e.xbutton.x_root;
            else if (e.type == KeyPress) {
                KeySym k = XLookupKeysym(&e.xkey, 0);
                if (k == XK_Escape || k == XK_q) fin = 1;
                else if (k == XK_space || k == XK_Right || k == XK_Return) { n = (n + 1) % 6; pinta = 2; }
                else if (k == XK_Left) { n = (n + 5) % 6; pinta = 2; }
            }
        }
        if (pinta == 2) { XSetWindowBackground(d, v, c[n]); XClearWindow(d, v); }
        if (pinta) { XClearArea(d, v, 0, H / 2 + 70, 300, 50, False); letrero(d, v, H, claro[n], x); XFlush(d); }
    }
    XUngrabKeyboard(d, CurrentTime); XDestroyWindow(d, v); XSync(d, False);
    return col < 0 || fin ? 0 : trata(d, col, 20);
}
int main(int n, char **v) {
    Display *d = XOpenDisplay(NULL); if (!d) { puts("No hay pantalla gráfica."); return 1; }
    signal(SIGINT, acaba); signal(SIGTERM, acaba); signal(SIGHUP, acaba);
    if (n == 1) return prueba(d);
    if (!strcmp(v[1], "reinicia")) return reinicia(d);
    char *f; long x = strtol(v[1], &f, 10); double m = n > 2 ? atof(v[2]) : 20;
    if (*f || f == v[1] || x < 0 || x >= DisplayWidth(d, DefaultScreen(d)) || m <= 0 || m > 120) { puts("Uso: pixeles | pixeles COLUMNA [minutos] | pixeles reinicia"); return 1; }
    return trata(d, x, m);
}
