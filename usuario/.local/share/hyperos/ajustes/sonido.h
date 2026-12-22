// Volumen y dispositivos con libpulse (PipeWire incluido). Solo hay conexion con la pagina a la vista
#pragma once
#include <pulse/pulseaudio.h>
#include <pulse/glib-mainloop.h>
#include <QObject>
#include <QTimer>
#include <QVariant>
class Sonido : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool listo MEMBER listo NOTIFY cambia) Q_PROPERTY(bool falla MEMBER falla NOTIFY cambia)
    Q_PROPERTY(QVariantList salidas MEMBER sal NOTIFY cambia) Q_PROPERTY(QVariantList entradas MEMBER ent NOTIFY cambia) Q_PROPERTY(QVariantList apps MEMBER aps NOTIFY cambia)
    Q_PROPERTY(QVariantMap salida MEMBER sA NOTIFY cambia) Q_PROPERTY(QVariantMap entrada MEMBER eA NOTIFY cambia)
public:
    static Sonido *uno();
    Q_INVOKABLE void mira(bool v);
    Q_INVOKABLE void volumen(const QString &que, uint i, double v);        // que: salida, entrada, app
    Q_INVOKABLE void silencio(const QString &que, uint i, bool v);
    Q_INVOKABLE void elige(const QString &que, const QString &nombre);
    void estado(pa_context *c); void suceso() { if (!pronto.isActive()) pronto.start(); } void pide();
    struct Uno { uint i; QString nombre, desc, puerto, icono; pa_cvolume v; bool mudo, monitor; int canales; };
    QVector<Uno> s, e, a, s2, e2, a2; QString defS, defE; void junta();
Q_SIGNALS:
    void cambia();
private:
    Sonido(); void inventa(); QVector<Uno> &de(const QString &q) { return q == "salida" ? s : q == "entrada" ? e : a; }
    bool listo = false, falla = false; QVariantList sal, ent, aps; QVariantMap sA, eA; QTimer pronto; pa_glib_mainloop *ml = nullptr; pa_context *cx = nullptr;
};
