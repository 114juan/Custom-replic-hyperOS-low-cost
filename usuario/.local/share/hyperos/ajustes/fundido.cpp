// xfdesktop cambia de imagen en un solo cuadro. Aqui se pone una copia del escritorio justo encima de el (y debajo de todas las ventanas),
// se cambia el fondo por debajo y la copia se desvanece. Si algo falla o no hay compositor, el cambio es el de siempre
#include "fundido.h"
#include <QCoreApplication>
#include <QThreadPool>
#include <algorithm>
#include <chrono>
#include <thread>
#include <X11/Xatom.h>
#include <X11/Xlib.h>
#include <X11/extensions/Xdamage.h>
#include <X11/extensions/shape.h>
#undef Bool
#undef None
using namespace std::chrono;
static void pausa(int ms) { std::this_thread::sleep_for(milliseconds(ms)); }
struct Copia {
    Display *d = nullptr; Window v = 0, esc = 0; Damage dano = 0; int evento = 0;
    ~Copia() { if (d) { if (v) XDestroyWindow(d, v); XCloseDisplay(d); } }
    bool pon() {
        d = XOpenDisplay(nullptr); int e; if (!d || !XDamageQueryExtension(d, &evento, &e) || !XGetSelectionOwner(d, XInternAtom(d, "_NET_WM_CM_S0", 0))) return false;
        const Window raiz = DefaultRootWindow(d); Atom t; int f; unsigned long n, q; unsigned char *p = nullptr;
        if (XGetWindowProperty(d, raiz, XInternAtom(d, "XFCE_DESKTOP_WINDOW", 0), 0, 1, 0, XA_WINDOW, &t, &f, &n, &q, &p) || !p) return false;
        if (n) esc = *reinterpret_cast<Window *>(p); XFree(p); XWindowAttributes a; if (!esc || !XGetWindowAttributes(d, esc, &a) || a.map_state != IsViewable) return false;
        Window marco = esc; for (;;) { Window r, padre, *h = nullptr; unsigned c; if (!XQueryTree(d, marco, &r, &padre, &h, &c)) return false; if (h) XFree(h); if (padre == raiz || !padre) break; marco = padre; }   // la que esta a la altura de las demas ventanas
        int x, y; Window w; XTranslateCoordinates(d, esc, raiz, 0, 0, &x, &y, &w);
        const Pixmap img = XCreatePixmap(d, raiz, a.width, a.height, a.depth); XGCValues g; g.subwindow_mode = IncludeInferiors; g.graphics_exposures = 0; GC gc = XCreateGC(d, img, GCSubwindowMode | GCGraphicsExposures, &g); XCopyArea(d, esc, img, gc, 0, 0, a.width, a.height, 0, 0); XFreeGC(d, gc);
        XSetWindowAttributes s; s.override_redirect = 1; s.background_pixmap = img; s.border_pixel = 0; s.colormap = a.colormap;
        v = XCreateWindow(d, raiz, x, y, a.width, a.height, 0, a.depth, InputOutput, a.visual, CWOverrideRedirect | CWBackPixmap | CWBorderPixel | CWColormap, &s); XFreePixmap(d, img);
        const Atom tipo = XInternAtom(d, "_NET_WM_WINDOW_TYPE_DESKTOP", 0); XChangeProperty(d, v, XInternAtom(d, "_NET_WM_WINDOW_TYPE", 0), XA_ATOM, 32, PropModeReplace, reinterpret_cast<const unsigned char *>(&tipo), 1);   // picom no anima ni da sombra a las de este tipo
        XShapeCombineRectangles(d, v, ShapeInput, 0, 0, nullptr, 0, ShapeSet, 0);   // los clics pasan al escritorio
        XWindowChanges c; c.sibling = marco; c.stack_mode = Above; XConfigureWindow(d, v, CWSibling | CWStackMode, &c); XMapWindow(d, v); XSync(d, 0); return true;
    }
    void vigila() { dano = XDamageCreate(d, esc, XDamageReportNonEmpty); XSync(d, 0); }
    // true cuando el escritorio se ha repintado y lleva 60 ms sin tocarse (con dos cambios seguidos llegan dos repintados)
    bool espera(int ms) {
        const auto t0 = steady_clock::now(); auto ult = t0; bool visto = false;
        for (;;) {
            while (XPending(d)) { XEvent e; XNextEvent(d, &e); if (e.type == evento + XDamageNotify) { visto = true; ult = steady_clock::now(); XDamageSubtract(d, dano, 0, 0); XFlush(d); } }
            const auto ya = steady_clock::now(); if (visto && (ya - ult > milliseconds(60) || ya - t0 > milliseconds(ms))) return true; if (ya - t0 > milliseconds(ms)) return false; pausa(8);
        }
    }
    void desvanece(int ms) {
        const Atom o = XInternAtom(d, "_NET_WM_WINDOW_OPACITY", 0); const auto t0 = steady_clock::now();
        for (int i = 1;; i++) { const double u = std::min(1.0, duration<double, std::milli>(steady_clock::now() - t0).count() / ms), k = u * u * (3 - 2 * u); const unsigned long x = (1 - k) * 0xffffffffu; XChangeProperty(d, v, o, XA_CARDINAL, 32, PropModeReplace, reinterpret_cast<const unsigned char *>(&x), 1); XFlush(d); if (u >= 1) break; std::this_thread::sleep_until(t0 + microseconds(16667 * i)); }
        pausa(40);
    }
};
void conFundido(std::function<void()> cambia) {
    static const bool manso = (XSetErrorHandler([](Display *, XErrorEvent *) { return 0; }), true); Q_UNUSED(manso)   // si xfdesktop se reinicia a medias, que no se lleve la ventana por delante
    QThreadPool::globalInstance()->start([cambia] {
        Copia c; const bool va = c.pon(); if (va) { pausa(50); c.vigila(); }   // que el compositor la haya dibujado antes de cambiar nada
        QMetaObject::invokeMethod(qApp, cambia, Qt::QueuedConnection); if (!va) return;
        if (c.espera(1500)) c.desvanece(420);   // si el fondo era el mismo no se pinta nada: la copia se quita sin que se note
    });
}
