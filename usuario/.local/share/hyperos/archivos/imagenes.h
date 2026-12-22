#pragma once
#include <QImage>
#include <QQuickAsyncImageProvider>
#include <QThreadPool>
QImage pintaIcono(const QString &clave, int lado);   // carpetas, hojas de tipo y cuadros de la barra lateral
QSize tamImagen(const QString &ruta);
class Iconos : public QQuickImageProvider { public: Iconos() : QQuickImageProvider(Image) {} QImage requestImage(const QString &id, QSize *t, const QSize &p) override; };
class Miniaturas : public QQuickAsyncImageProvider { public: Miniaturas(); QQuickImageResponse *requestImageResponse(const QString &id, const QSize &p) override; QThreadPool pozo; };
