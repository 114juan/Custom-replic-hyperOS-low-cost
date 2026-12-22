#include <gio/gio.h>
#include "apps.h"
#include "bt.h"
#include "bus.h"
#include "imagenes.h"
#include "nucleo.h"
#include "pantalla.h"
#include "red.h"
#include "sistema.h"
#include "sonido.h"
#include "teclado.h"
#include "xf.h"
#include <QElapsedTimer>
#include <QFont>
#include <QGuiApplication>
#include <QIcon>
#include <QImageReader>
#include <QLoggingCategory>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickWindow>
#include <QTimer>
#include <cstring>
#include <malloc.h>
#include <unistd.h>
// Una sola copia por D-Bus: org.hyperos.Ajustes, metodo Abre(seccion)
static const char *BUS = "org.hyperos.Ajustes", *OBJ = "/org/hyperos/Ajustes"; static std::function<void(const QString &)> abreV;
static bool yaAbierto(const QString &s) { GDBusConnection *c = bus::sesion(); if (!c) return false; GError *e = nullptr; GVariant *v = g_dbus_connection_call_sync(c, BUS, OBJ, BUS, "Abre", g_variant_new("(s)", s.toUtf8().constData()), nullptr, G_DBUS_CALL_FLAGS_NO_AUTO_START, 3000, nullptr, &e);
    if (v) { g_variant_unref(v); return true; } const bool tarda = g_error_matches(e, G_IO_ERROR, G_IO_ERROR_TIMED_OUT) || g_error_matches(e, G_DBUS_ERROR, G_DBUS_ERROR_NO_REPLY); g_clear_error(&e); return tarda; }   // si existe pero va ocupada, no se abre otra
static void sirve() {
    static GDBusNodeInfo *n = g_dbus_node_info_new_for_xml("<node><interface name='org.hyperos.Ajustes'><method name='Abre'><arg type='s' direction='in'/></method></interface></node>", nullptr);
    static const GDBusInterfaceVTable t = {[](GDBusConnection *, const gchar *, const gchar *, const gchar *, const gchar *, GVariant *p, GDBusMethodInvocation *i, gpointer) { const gchar *s; g_variant_get(p, "(&s)", &s); const QString q = QString::fromUtf8(s); g_dbus_method_invocation_return_value(i, nullptr); if (abreV) abreV(q); }, nullptr, nullptr, {nullptr}};
    g_bus_own_name(G_BUS_TYPE_SESSION, BUS, G_BUS_NAME_OWNER_FLAGS_NONE, [](GDBusConnection *c, const gchar *, gpointer) { g_dbus_connection_register_object(c, OBJ, n->interfaces[0], &t, nullptr, nullptr, nullptr); }, nullptr, nullptr, nullptr, nullptr);
}
template <class T> static QObject *unico(QQmlEngine *, QJSEngine *) { T *t = T::uno(); QQmlEngine::setObjectOwnership(t, QQmlEngine::CppOwnership); return t; }
int main(int c, char **v) {
    QElapsedTimer reloj; reloj.start(); QString sec; bool color = false; int lectura = -1; for (int i = 1; i < c; i++) { if (!strcmp(v[i], "--color")) color = true; else if (!strcmp(v[i], "--lectura") && i + 1 < c) lectura = !strcmp(v[++i], "si"); else if (v[i][0] != '-') sec = QString::fromLocal8Bit(v[i]); }
    if (lectura >= 0) { QCoreApplication a(c, v); Nucleo::uno()->recuerda("lectura.activo", lectura == 1); return Pantalla::reaplica(true) ? 0 : 1; }   // desde el centro de control
    if (color) { QCoreApplication a(c, v); return Pantalla::reaplica() ? 0 : 1; }
    if (yaAbierto(sec)) return 0; mallopt(M_ARENA_MAX, 2);
    if (qEnvironmentVariableIsEmpty("QSG_RHI_BACKEND")) QQuickWindow::setGraphicsApi(QSGRendererInterface::OpenGL);
    QLoggingCategory::setFilterRules("qt.svg*=false"); qputenv("QT_NO_XDG_DESKTOP_PORTAL", "1");   // sin portal: no se usa y despertarlo cuesta tiempo y memoria
    const QByteArray tema = qgetenv("QT_QPA_PLATFORMTHEME"); qputenv("QT_QPA_PLATFORMTHEME", "generic");   // el tema de GTK no aporta nada aqui y retrasa la ventana 0,1 s
    QGuiApplication app(c, v); qunsetenv("QT_NO_XDG_DESKTOP_PORTAL"); if (tema.isEmpty()) qunsetenv("QT_QPA_PLATFORMTHEME"); else qputenv("QT_QPA_PLATFORMTHEME", tema);
    QIcon::setThemeName(Xf::uno()->lee("xsettings", "/Net/IconThemeName", "hicolor").toString());
    app.setApplicationName("hyper-ajustes"); app.setApplicationDisplayName("Ajustes"); app.setDesktopFileName("hyper-ajustes"); app.setQuitOnLastWindowClosed(false); app.setWindowIcon(QIcon::fromTheme("org.xfce.settings.manager")); QImageReader::setAllocationLimit(512);
    QFont f("MiSans Latin"); f.setPixelSize(16); app.setFont(f); QQuickWindow::setTextRenderType(QQuickWindow::NativeTextRendering); QQuickWindow::setDefaultAlphaBuffer(false);
    QQmlEngine m; m.addImageProvider("app", new Iconos); m.addImageProvider("fondo", new Miniaturas);
    qmlRegisterSingletonType<Nucleo>("Hyper", 1, 0, "Sis", unico<Nucleo>); qmlRegisterSingletonType<Xf>("Hyper", 1, 0, "Xf", unico<Xf>); qmlRegisterSingletonType<Red>("Hyper", 1, 0, "Red", unico<Red>); qmlRegisterSingletonType<Bt>("Hyper", 1, 0, "Bt", unico<Bt>); qmlRegisterSingletonType<Sonido>("Hyper", 1, 0, "Sonido", unico<Sonido>);
    qmlRegisterSingletonType<Pantalla>("Hyper", 1, 0, "Pantalla", unico<Pantalla>); qmlRegisterSingletonType<Teclado>("Hyper", 1, 0, "Teclado", unico<Teclado>); qmlRegisterSingletonType<Apps>("Hyper", 1, 0, "Apps", unico<Apps>); qmlRegisterSingletonType<Sistema>("Hyper", 1, 0, "Sistema", unico<Sistema>); qmlRegisterType<Ajuste>("Hyper", 1, 0, "Ajuste");
    const QString dev = qEnvironmentVariable("HYPER_QML"); QQmlComponent k(&m, dev.isEmpty() ? QUrl("qrc:/qml/Ventana.qml") : QUrl::fromLocalFile(dev + "/Ventana.qml")); if (k.isError()) { qCritical().noquote() << k.errorString(); return 1; }
    QQuickWindow *w = nullptr;
    abreV = [&](const QString &s) { // la misma ventana cambia de seccion; si se cerro, se crea otra
        if (w) { if (!s.isEmpty()) QMetaObject::invokeMethod(w, "ve", Q_ARG(QVariant, s), Q_ARG(QVariant, QVariant())); if (w->windowStates() & Qt::WindowMinimized) w->showNormal(); w->show(); w->raise(); w->requestActivate(); return; }
        QObject *o = k.createWithInitialProperties({{"inicio", s}}); w = qobject_cast<QQuickWindow *>(o); if (!w) { qCritical().noquote() << k.errorString(); return; }
        QObject::connect(w, &QWindow::visibilityChanged, w, [](QWindow::Visibility x) { Nucleo::uno()->ponVisible(x != QWindow::Hidden && x != QWindow::Minimized); });
        QObject::connect(w, &QQuickWindow::closing, w, [&w](QQuickCloseEvent *) { QQuickWindow *x = w; w = nullptr; Nucleo::uno()->ponVisible(false); QTimer::singleShot(0, x, [x] { x->deleteLater(); QTimer::singleShot(50, Nucleo::uno(), &Nucleo::quizaSal); }); });
        if (qEnvironmentVariableIsSet("HYPER_TIEMPO")) QObject::connect(w, &QQuickWindow::frameSwapped, w, [&reloj, w] { static bool ya = false; if (!ya) { ya = true; fprintf(stderr, "TIEMPO primer cuadro: %lld ms\n", static_cast<long long>(reloj.elapsed())); } }, Qt::QueuedConnection);
        if (qEnvironmentVariableIsSet("HYPER_CUADROS")) { // por cada animacion: cuadros, media, peor hueco y cuantos pasaron de 25 ms
            struct Tanda { QElapsedTimer t; int n = 0, lentos = 0; double suma = 0, peor = 0; }; auto *q = new Tanda; auto *fin = new QTimer(w); fin->setSingleShot(true); fin->setInterval(120);
            QObject::connect(fin, &QTimer::timeout, w, [q] { if (q->n > 5) fprintf(stderr, "CUADROS %d en %.0f ms, media %.1f ms, peor %.1f ms, lentos %d\n", q->n, q->suma, q->suma / q->n, q->peor, q->lentos); *q = Tanda(); });
            QObject::connect(w, &QQuickWindow::frameSwapped, w, [q, fin] { if (q->t.isValid()) { const double d = q->t.nsecsElapsed() / 1e6; if (d < 120) { q->n++; q->suma += d; q->peor = qMax(q->peor, d); q->lentos += d > 25; } } q->t.start(); fin->start(); }, Qt::QueuedConnection); }
        w->show(); w->requestActivate(); };
    QTimer::singleShot(4000, &app, [] { malloc_trim(0); }); QObject::connect(Nucleo::uno(), &Nucleo::visibleCambia, &app, [&app] { if (!Nucleo::uno()->visible()) QTimer::singleShot(1500, &app, [] { malloc_trim(0); }); });
    sirve(); abreV(sec); if (!w) return 1; return app.exec();
}
