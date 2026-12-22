// AltGr+flechas = rueda del ratón fluida.  Ctrl+Alt+2 = @
// Solo recibe esas combinaciones; el resto del teclado no pasa por aquí.
// Compilar: gcc -O2 -Wall -Wextra -o ~/.local/bin/teclas-raton ~/setup/teclas-raton.c -lX11 -lXtst -lm
#include <X11/XKBlib.h>
#include <X11/Xlib.h>
#include <X11/extensions/XTest.h>
#include <X11/keysym.h>
#include <fcntl.h>
#include <linux/uinput.h>
#include <math.h>
#include <poll.h>
#include <stdio.h>
#include <string.h>
#include <sys/ioctl.h>
#include <time.h>
#include <unistd.h>

// Ajustes. Medido en Chrome: 1 unidad = 1 px (120 = un paso de rueda)
#define TOQUE     75.0     // recorrido de una pulsación corta
#define V_INICIAL 420.0    // unidades/s al empezar a mantener
#define V_MAXIMA  3000.0   // unidades/s tras mantener
#define ESPERA    0.25     // segundos antes de empezar a acelerar
#define T_ACELERA 1.6      // segundos desde ahí hasta la máxima
#define ARRANQUE  0.07     // segundos, suavidad al empezar
#define FRENADO   0.10     // segundos, suavidad al soltar (0.06 si va rápido)
#define PASO_MS   8

static Display *d;
static Window raiz;
static int ui = -1, err;
static KeyCode k_sube, k_baja, k_dos, k_arroba, k_altgr, k_shift;
static int nivel_arroba;
static int dir, pulsada, pendientes, agarrado, ocupadas;
static double t0, t_ant, t_mira, t_arroba, vel, recorrido, frac;
static int acum;

static double ahora(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec + t.tv_nsec / 1e9; }
static int al_error(Display *x, XErrorEvent *e) { (void)x; err = e->error_code; return 0; }

static int crea_rueda(void) {
    int f = open("/dev/uinput", O_WRONLY | O_NONBLOCK | O_CLOEXEC);
    if (f < 0) return -1;
    ioctl(f, UI_SET_EVBIT, EV_KEY); ioctl(f, UI_SET_KEYBIT, BTN_LEFT); ioctl(f, UI_SET_KEYBIT, BTN_RIGHT); ioctl(f, UI_SET_KEYBIT, BTN_MIDDLE);
    ioctl(f, UI_SET_EVBIT, EV_REL); ioctl(f, UI_SET_RELBIT, REL_X); ioctl(f, UI_SET_RELBIT, REL_Y);
    ioctl(f, UI_SET_RELBIT, REL_WHEEL); ioctl(f, UI_SET_RELBIT, REL_WHEEL_HI_RES);
    struct uinput_setup s = {.id = {.bustype = BUS_VIRTUAL, .vendor = 0x1, .product = 0x1}};
    strcpy(s.name, "Rueda por teclado");
    if (ioctl(f, UI_DEV_SETUP, &s) < 0 || ioctl(f, UI_DEV_CREATE) < 0) { close(f); return -1; }
    return f;
}
static void ev(int tipo, int cod, int val) {
    struct input_event e = {.type = tipo, .code = cod, .value = val};
    if (write(ui, &e, sizeof e) < 0) perror("uinput");
}
static void rueda(double unidades) {           // siempre positivas; el sentido lo da dir
    frac += unidades; recorrido += unidades;
    int n = (int)frac; frac -= n;              // píxeles enteros
    if (!n) return;
    acum += n; int pasos = acum / 120; acum %= 120;
    if (ui >= 0) {
        ev(EV_REL, REL_WHEEL_HI_RES, n * dir);
        if (pasos) ev(EV_REL, REL_WHEEL, pasos * dir);
        ev(EV_SYN, SYN_REPORT, 0);
    } else {
        for (int i = 0; i < pasos; i++) { XTestFakeButtonEvent(d, dir > 0 ? 4 : 5, True, 0); XTestFakeButtonEvent(d, dir > 0 ? 4 : 5, False, 0); }
        XFlush(d);
    }
}
static int abajo(KeyCode k) { char m[32]; XQueryKeymap(d, m); return m[k / 8] >> (k % 8) & 1; }
static int modificadores(void) {               // ¿sigue pulsado algún Ctrl o Alt?
    char m[32]; int r = 0; XQueryKeymap(d, m);
    XModifierKeymap *mm = XGetModifierMapping(d);
    int filas[] = {ControlMapIndex, Mod1MapIndex};
    for (int f = 0; f < 2; f++) for (int i = 0; i < mm->max_keypermod; i++) {
        KeyCode k = mm->modifiermap[filas[f] * mm->max_keypermod + i];
        if (k && (m[k / 8] >> (k % 8) & 1)) r = 1;
    }
    XFreeModifiermap(mm); return r;
}
static void teclas(void) {
    k_sube = XKeysymToKeycode(d, XK_Up); k_baja = XKeysymToKeycode(d, XK_Down); k_dos = XKeysymToKeycode(d, XK_2);
    k_altgr = XKeysymToKeycode(d, XK_ISO_Level3_Shift); k_shift = XKeysymToKeycode(d, XK_Shift_L);
    k_arroba = 0;
    for (int n = 0; n < 3 && !k_arroba; n++) if (XkbKeycodeToKeysym(d, k_dos, 0, n) == XK_at) { k_arroba = k_dos; nivel_arroba = n; }
    for (int k = 8; k < 256 && !k_arroba; k++) for (int n = 0; n < 3 && !k_arroba; n++)
        if (XkbKeycodeToKeysym(d, k, 0, n) == XK_at) { k_arroba = k; nivel_arroba = n; }
}
static void agarra(KeyCode k, unsigned mod, const char *que) {
    unsigned extra[] = {0, LockMask, Mod2Mask, LockMask | Mod2Mask};
    err = 0;
    for (int i = 0; i < 4; i++) XGrabKey(d, k, mod | extra[i], raiz, False, GrabModeAsync, GrabModeAsync);
    XSync(d, False);
    if (err) ocupadas++;
    fprintf(stderr, "%s: %s\n", que, err ? "OCUPADO por otro programa, reintento" : "listo");
}
static void agarra_todo(void) {
    XUngrabKey(d, AnyKey, AnyModifier, raiz); teclas(); ocupadas = 0;
    agarra(k_sube, Mod5Mask, "AltGr+Arriba"); agarra(k_baja, Mod5Mask, "AltGr+Abajo");
    if (k_arroba) agarra(k_dos, ControlMask | Mod1Mask, "Ctrl+Alt+2");
}
static void escribe_arroba(void) {
    KeyCode m = nivel_arroba == 2 ? k_altgr : nivel_arroba == 1 ? k_shift : 0;
    if (m) XTestFakeKeyEvent(d, m, True, 0);
    XTestFakeKeyEvent(d, k_arroba, True, 0); XTestFakeKeyEvent(d, k_arroba, False, 0);
    if (m) XTestFakeKeyEvent(d, m, False, 0);
    XSync(d, False);
}
static void empieza(int sentido) {
    if (pulsada && dir == sentido) return;     // autorrepetición
    double t = ahora();
    if (dir != sentido) { frac = 0; acum = ui >= 0 ? 0 : 108; vel = 0; dir = sentido; }
    recorrido = 0; pulsada = 1; t0 = t_mira = t;
    if (vel <= 0) { t_ant = t; vel = V_INICIAL / 2; rueda(12); }   // responde ya, pero sin salto
}
static void avanza(void) {
    double t = ahora(), dt = t - t_ant; t_ant = t;
    if (dt > 0.05) dt = 0.05;
    if (pulsada && t - t_mira > 0.1) { t_mira = t; if (!abajo(dir > 0 ? k_sube : k_baja)) pulsada = 0; }
    double tau = vel > 1000 ? 0.06 : FRENADO;
    if (pulsada || recorrido + vel * tau < TOQUE) {
        double x = pulsada ? fmax(0, fmin(1, (t - t0 - ESPERA) / T_ACELERA)) : 0;
        double meta = V_INICIAL + (V_MAXIMA - V_INICIAL) * x * x * (3 - 2 * x);
        vel += (meta - vel) * (1 - exp(-dt / ARRANQUE));
    } else { vel *= exp(-dt / tau); if (vel < 50) { vel = 0; dir = 0; return; } }
    rueda(vel * dt);
}
int main(void) {
    setvbuf(stderr, NULL, _IOLBF, 0);
    if (!(d = XOpenDisplay(NULL))) { fprintf(stderr, "sin pantalla\n"); return 1; }
    raiz = DefaultRootWindow(d); XSetErrorHandler(al_error); XkbSetDetectableAutoRepeat(d, True, NULL);
    ui = crea_rueda(); fprintf(stderr, "rueda: %s\n", ui >= 0 ? "alta precision" : "clasica (sin permiso en /dev/uinput)");
    agarra_todo();
    struct pollfd p = {.fd = ConnectionNumber(d), .events = POLLIN};
    for (;;) {
        while (XPending(d)) {
            XEvent e; XNextEvent(d, &e);
            if (e.type == MappingNotify) {
                XRefreshKeyboardMapping(&e.xmapping);
                while (XCheckTypedEvent(d, MappingNotify, &e)) XRefreshKeyboardMapping(&e.xmapping);
                KeyCode a = k_sube, b = k_dos, c = k_arroba; int n = nivel_arroba; teclas();
                if (a != k_sube || b != k_dos || c != k_arroba || n != nivel_arroba) agarra_todo();
            } else if (e.type == KeyPress) {
                KeyCode k = e.xkey.keycode;
                if (k == k_sube && !agarrado) empieza(1);
                else if (k == k_baja && !agarrado) empieza(-1);
                else if (k == k_dos && (e.xkey.state & ControlMask) && (e.xkey.state & Mod1Mask)) {
                    if (!agarrado) { agarrado = XGrabKeyboard(d, raiz, False, GrabModeAsync, GrabModeAsync, CurrentTime) == GrabSuccess; pendientes = 0; }
                    if (pendientes < 20) pendientes++;
                    t_arroba = ahora();
                }
            } else if (e.type == KeyRelease) {
                if ((e.xkey.keycode == k_sube && dir > 0) || (e.xkey.keycode == k_baja && dir < 0)) pulsada = 0;
            }
        }
        if (pendientes) {                      // la @ sale al soltar Ctrl y Alt, para que no llegue como atajo
            int suelto = !modificadores();
            if (suelto || ahora() - t_arroba > 3) {
                XUngrabKeyboard(d, CurrentTime); XSync(d, False); agarrado = 0;
                if (suelto) for (int i = 0; i < pendientes; i++) escribe_arroba();
                pendientes = 0;
            }
        }
        if (dir) avanza();
        if (!XPending(d) && poll(&p, 1, dir ? PASO_MS : pendientes ? 15 : ocupadas ? 5000 : -1) == 0 && ocupadas && !dir && !pendientes) agarra_todo();
    }
}
