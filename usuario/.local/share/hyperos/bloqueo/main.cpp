// hyper-bloqueo: la pantalla del inicio de sesion, puesta dentro de la ventana de xfce4-screensaver. El candado (tapar la pantalla y retener el teclado) es suyo:
// si este programa se cae, el equipo SIGUE bloqueado, y a la segunda vez hyper-bloqueo-cuadro abre el cuadro de fabrica
#include "bloqueo.h"
#include <QAbstractNativeEventFilter>
#include <QGuiApplication>
#include <QQmlComponent>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQuickWindow>
#include <QScreen>
#include <QStyleHints>
#include <QTimer>
#include <csignal>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <functional>
#include <unistd.h>
#include <xcb/xcb.h>
static char fallos[300];
void sinFallos() { if (*fallos) unlink(fallos); }
static void adios(int) { if (*fallos) unlink(fallos); apuntaSueno(); _exit(0); }   // nos cierra el bloqueador: no es un fallo
struct Metida : QAbstractNativeEventFilter {   // avisa cuando el bloqueador ya nos ha metido en su ventana
    xcb_window_t w = 0; std::function<void()> f;
    bool nativeEventFilter(const QByteArray &t, void *m, qintptr *) override { if (t == "xcb_generic_event_t" && f) { auto *e = static_cast<xcb_generic_event_t *>(m); if ((e->response_type & 0x7f) == XCB_REPARENT_NOTIFY && reinterpret_cast<xcb_reparent_notify_event_t *>(e)->window == w) { auto g = std::move(f); f = nullptr; QTimer::singleShot(0, qApp, g); } } return false; }
};
int main(int c, char **v) {
    if (c == 2 && !strcmp(v[1], "--apunta")) { apuntaSueno(); return 0; }   // al empezar la sesion: lo dormido hasta ahora no cuenta
    int an = 0, al = 0; for (int i = 1; i < c; i++) { sscanf(v[i], "--width=%d", &an); sscanf(v[i], "--height=%d", &al); }
    if (const char *r = getenv("XDG_RUNTIME_DIR")) snprintf(fallos, sizeof fallos, "%.250s/hyper-bloqueo.fallos", r);
    signal(SIGTERM, adios); signal(SIGPIPE, SIG_IGN); alarm(12);   // si se cuelga antes de pintar, SIGALRM lo mata
    qputenv("QT_NO_XDG_DESKTOP_PORTAL", "1"); qputenv("QT_QPA_PLATFORMTHEME", "generic"); qputenv("QT_IM_MODULE", "none"); qputenv("QT_QPA_PLATFORM", "xcb"); qunsetenv("QT_SCALE_FACTOR"); qunsetenv("QML_IMPORT_PATH"); qunsetenv("QML2_IMPORT_PATH");
    if (qEnvironmentVariableIsEmpty("QSG_RHI_BACKEND")) QQuickWindow::setGraphicsApi(QSGRendererInterface::OpenGL);
    int uno = 1; char *solo[] = {v[0], nullptr}; QGuiApplication app(uno, solo); app.setApplicationName("hyper-bloqueo"); app.setQuitOnLastWindowClosed(false); app.styleHints()->setCursorFlashTime(0);   // el cursor de escritura no se ve: que no repinte dos veces por segundo
    QQuickWindow::setTextRenderType(QQuickWindow::NativeTextRendering); QQuickWindow::setDefaultAlphaBuffer(false);
    if (an < 100 || al < 100) { const QSize s = app.primaryScreen()->size(); an = s.width(); al = s.height(); }
    Bloqueo b; QQmlEngine m; m.rootContext()->setContextProperty("Ent", &b); m.rootContext()->setContextProperty("lentitud", 1.);
    QQmlComponent k(&m, QUrl("qrc:/qml/Entrada.qml")); QObject *o = k.create(); auto *w = qobject_cast<QQuickWindow *>(o); if (!w) { qWarning("%s", qPrintable(k.errorString())); return 4; }
    // la ventana nace oculta y del tamaño de la pantalla; se enseña cuando ya esta dentro de la del bloqueador
    w->setGeometry(0, 0, an, al); w->setMinimumSize(QSize(an, al)); w->create(); Metida f; f.w = w->winId(); f.f = [w] { w->show(); }; app.installNativeEventFilter(&f);
    QTimer pulso; pulso.setInterval(5000); QObject::connect(&pulso, &QTimer::timeout, [] { alarm(25); });   // y si se cuelga despues, tambien
    QObject::connect(w, &QQuickWindow::frameSwapped, &app, [&pulso] { alarm(25); pulso.start(); }, Qt::SingleShotConnection);
    printf("WINDOW ID=%lu\n", static_cast<unsigned long>(w->winId())); fflush(stdout);
    return app.exec();
}
