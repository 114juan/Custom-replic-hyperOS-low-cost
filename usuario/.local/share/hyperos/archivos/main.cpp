#include "gio.h"
#include "imagenes.h"
#include "motor.h"
#include "vista.h"
#include <QDir>
#include <QElapsedTimer>
#include <QFont>
#include <QIcon>
#include <QPixmap>
#include <QTimer>
#include <QFileInfo>
#include <QGuiApplication>
#include <QImageReader>
#include <QQmlApplicationEngine>
#include <QQmlComponent>
#include <QQmlContext>
#include <QQuickWindow>
#include <QSurfaceFormat>
#include <qguiapplication_platform.h>
#include <unistd.h>
#include <QStandardPaths>
#include <xcb/xcb.h>
int main(int c, char **v) {
    QStringList rutas; for (int i = 1; i < c; i++) { QString r = QString::fromLocal8Bit(v[i]); if (r.startsWith("file://")) r = QUrl(r).toLocalFile(); if (!r.isEmpty() && !r.startsWith("--") && !r.startsWith("sel:")) rutas << QDir::cleanPath(QFileInfo(r).absoluteFilePath()); }
    if (rutas.isEmpty() && c > 1 && !qstrcmp(v[1], "--fotos")) rutas << QStandardPaths::writableLocation(QStandardPaths::PicturesLocation);
    const bool servicio = c > 1 && !qstrcmp(v[1], "--servicio"); // lo arranca D-Bus: espera ordenes sin abrir ventana
    if (!servicio && qEnvironmentVariableIsEmpty("HYPER_SOLO") && gio::yaAbierto(rutas)) return 0; // otra copia abre la ventana: casi instantaneo
    qputenv("QSG_RENDER_LOOP", "threaded"); QGuiApplication::setDesktopFileName("hyper-archivos"); QGuiApplication app(c, v); app.setApplicationName("hyper-archivos"); app.setQuitOnLastWindowClosed(false); app.setWindowIcon(QIcon::fromTheme("system-file-manager", QIcon(QPixmap::fromImage(pintaIcono("carpeta", 64))))); QImageReader::setAllocationLimit(512);
    QFont f("MiSans Latin"); f.setPixelSize(14); app.setFont(f); QQuickWindow::setTextRenderType(QQuickWindow::NativeTextRendering); QQuickWindow::setDefaultAlphaBuffer(false);
    QQmlEngine m; m.addImageProvider("ico", new Iconos); m.addImageProvider("mini", new Miniaturas); Motor *mt = Motor::uno(); QQmlEngine::setObjectOwnership(mt, QQmlEngine::CppOwnership); qmlRegisterSingletonInstance("Hyper", 1, 0, "Motor", mt); qmlRegisterType<Vista>("Hyper", 1, 0, "Vista");
    QQmlComponent k(&m, QUrl("qrc:/qml/Ventana.qml")); if (k.isError()) { qCritical().noquote() << k.errorString(); return 1; }
    QQmlComponent kf(&m, QUrl("qrc:/qml/Visor.qml")); if (kf.isError()) qCritical().noquote() << kf.errorString();
    auto abre = [&](const QStringList &rs) {
        QStringList l = rs.isEmpty() ? QStringList{mt->casa} : rs; for (QString r : l) { const bool sel = r.startsWith("sel:"); if (sel) r = r.mid(4); QFileInfo i(r); const bool dir = i.isDir() && !sel, foto = !sel && i.isFile() && tipoDe(i.fileName(), 0100644) == Imagen; QObject *o = foto ? kf.createWithInitialProperties({{"inicio", i.absoluteFilePath()}}) : k.createWithInitialProperties({{"inicio", dir ? r : i.exists() ? i.path() : mt->casa}, {"elegido", !dir && i.exists() ? r : QString()}}); auto *w = qobject_cast<QQuickWindow *>(o); if (!w) { qCritical().noquote() << k.errorString(); continue; } QObject::connect(w, &QQuickWindow::closing, w, [w, mt] { QTimer::singleShot(0, w, [w, mt] { w->deleteLater(); QTimer::singleShot(50, mt, &Motor::quizaSal); }); });
        if (qEnvironmentVariableIsSet("HYPER_CUADROS")) { // por cada animacion: cuadros, media, peor hueco y cuantos pasaron de 25 ms
            struct Tanda { QElapsedTimer t; int n = 0, lentos = 0; double suma = 0, peor = 0; }; auto *q = new Tanda; auto *fin = new QTimer(w); fin->setSingleShot(true); fin->setInterval(120);
            QObject::connect(fin, &QTimer::timeout, w, [q] { if (q->n > 5) fprintf(stderr, "CUADROS %d en %.0f ms, media %.1f ms, peor %.1f ms, lentos %d\n", q->n, q->suma, q->suma / q->n, q->peor, q->lentos); *q = Tanda(); });
            QObject::connect(w, &QQuickWindow::frameSwapped, w, [q, fin] { if (q->t.isValid()) { const double d = q->t.nsecsElapsed() / 1e6; if (d < 120) { q->n++; q->suma += d; q->peor = qMax(q->peor, d); q->lentos += d > 25; } } q->t.start(); fin->start(); }, Qt::QueuedConnection); }
            if (foto) { // su propia clase de ventana: icono y nombre propios en el dock
                w->setIcon(QIcon::fromTheme("multimedia-photo-viewer")); const xcb_window_t id = xcb_window_t(w->winId()); if (auto *x = app.nativeInterface<QNativeInterface::QX11Application>()) { static const char cl[] = "hyper-fotos\0hyper-fotos"; xcb_change_property(x->connection(), XCB_PROP_MODE_REPLACE, id, XCB_ATOM_WM_CLASS, XCB_ATOM_STRING, 8, sizeof cl, cl); } }
            w->show(); w->requestActivate(); } };
    QObject::connect(mt, &Motor::quiereVer, &app, abre);
    gio::sirve(abre); if (servicio) mt->quizaSal(); else abre(rutas); return app.exec();
}
