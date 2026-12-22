// Canales de xfconf. «Ajuste» enlaza una propiedad con la interfaz y se entera si la cambia otro programa
#pragma once
#include <QObject>
#include <QQmlParserStatus>
#include <QVariant>
class Xf : public QObject {
    Q_OBJECT
public:
    static Xf *uno();
    Q_INVOKABLE QVariant lee(const QString &canal, const QString &prop, const QVariant &def = {});
    Q_INVOKABLE void pon(const QString &canal, const QString &prop, const QVariant &v, const QString &tipo);   // bool int uint double string lista
    Q_INVOKABLE void quita(const QString &canal, const QString &prop);                                         // con todo lo que cuelga
    Q_INVOKABLE QVariantMap todas(const QString &canal, const QString &base = {});
Q_SIGNALS:
    void cambio(const QString &canal, const QString &prop);
};
class Ajuste : public QObject, public QQmlParserStatus {
    Q_OBJECT
    Q_INTERFACES(QQmlParserStatus)
    Q_PROPERTY(QString canal MEMBER canal) Q_PROPERTY(QString prop MEMBER prop) Q_PROPERTY(QString tipo MEMBER tipo) Q_PROPERTY(QVariant def MEMBER def)
    Q_PROPERTY(QVariant valor READ valor WRITE pon NOTIFY valorCambia)
public:
    QVariant valor() const { return val; } void pon(const QVariant &v); void classBegin() override {} void componentComplete() override;
Q_SIGNALS:
    void valorCambia();
private:
    void relee(); QString canal, prop, tipo = "string"; QVariant def, val;
};
