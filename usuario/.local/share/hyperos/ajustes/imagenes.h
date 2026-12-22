// Iconos de aplicaciones y miniaturas de fondos, siempre fuera del hilo de la interfaz
#pragma once
#include <QQuickAsyncImageProvider>
#include <QThreadPool>
class Iconos : public QQuickAsyncImageProvider { public: Iconos(); ~Iconos() override; QQuickImageResponse *requestImageResponse(const QString &id, const QSize &p) override; QThreadPool pozo; };
class Miniaturas : public QQuickAsyncImageProvider { public: Miniaturas(); ~Miniaturas() override; QQuickImageResponse *requestImageResponse(const QString &id, const QSize &p) override; QThreadPool pozo; };
