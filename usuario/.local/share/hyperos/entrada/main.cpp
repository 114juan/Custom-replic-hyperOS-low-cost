// hyper-entrada: inicio de sesion como la pantalla de bloqueo de HyperOS. Si algo falla sale con error y el guion que la lanza abre la de fabrica
#include "entrada.h"
#include <QCursor>
#include <QGuiApplication>
#include <QQmlComponent>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQuickWindow>
#include <QScreen>
#include <X11/Xlib.h>
#include <unistd.h>
int main(int c, char **v) {
    const bool ensayo = qEnvironmentVariable("HYPER_ENSAYO") == "1"; qputenv("QT_NO_XDG_DESKTOP_PORTAL", "1"); qputenv("QT_QPA_PLATFORMTHEME", "generic"); qputenv("QT_IM_MODULE", "none");
    if (qEnvironmentVariableIsEmpty("QSG_RHI_BACKEND")) QQuickWindow::setGraphicsApi(QSGRendererInterface::OpenGL);
    alarm(12);
    QGuiApplication app(c, v); app.setApplicationName("hyper-entrada"); QQuickWindow::setTextRenderType(QQuickWindow::NativeTextRendering); QQuickWindow::setDefaultAlphaBuffer(false);
    auto *x = app.nativeInterface<QNativeInterface::QX11Application>(); Display *d = x ? x->display() : nullptr;
    if (d) { XSetWindowBackground(d, DefaultRootWindow(d), BlackPixel(d, DefaultScreen(d))); XClearWindow(d, DefaultRootWindow(d)); XFlush(d); }   // nada de destellos al entrar ni al salir
    Entrada e(ensayo); if (!e.conecta()) return 5;
    QQmlEngine m; m.rootContext()->setContextProperty("Ent", &e); m.rootContext()->setContextProperty("lentitud", qMax(1., qEnvironmentVariable("HYPER_LENTO").toDouble()));
    QQmlComponent k(&m, QUrl("qrc:/qml/Entrada.qml")); QObject *o = k.create(); auto *w = qobject_cast<QQuickWindow *>(o); if (!w) { qWarning("%s", qPrintable(k.errorString())); return 4; }
    // si no llega a pintar, SIGALRM lo mata (aunque este colgado) y el guion abre la de fabrica
    QObject::connect(w, &QQuickWindow::frameSwapped, &app, [] { alarm(0); }, Qt::SingleShotConnection);
    w->setGeometry(app.primaryScreen()->geometry()); QObject::connect(app.primaryScreen(), &QScreen::geometryChanged, w, [w](const QRect &r) { w->setGeometry(r); });
    w->show(); w->requestActivate(); if (d) { XSync(d, False); XSetInputFocus(d, w->winId(), RevertToPointerRoot, CurrentTime); XFlush(d); }
    const int r = app.exec(); delete w; return r;
}
