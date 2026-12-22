// Habla con PAM y con el bloqueador de XFCE. Se presenta a la pantalla con los mismos nombres que Entrada (el inicio de sesion): las dos usan el mismo Entrada.qml
#pragma once
#include <QObject>
#include <QString>
class Bloqueo : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool bloqueo READ bloqueo CONSTANT)
    Q_PROPERTY(QString nombre READ nombre CONSTANT)
    Q_PROPERTY(int cuantos READ cuantos CONSTANT)
    Q_PROPERTY(int bateria READ bateria NOTIFY estadoCambia)
    Q_PROPERTY(bool cargando READ cargando NOTIFY estadoCambia)
    Q_PROPERTY(bool red READ red NOTIFY estadoCambia)
    Q_PROPERTY(bool mayus READ mayus NOTIFY mayusCambia)
    Q_PROPERTY(bool h24 READ h24 CONSTANT)
    Q_PROPERTY(bool dormida READ dormida NOTIFY dormidaCambia)   // el equipo se ha suspendido desde la ultima vez que se desbloqueo
public:
    Bloqueo();
    bool bloqueo() const { return true; } QString nombre() const { return m_nombre; } int cuantos() const { return 1; }
    bool h24() const { return m_h24; } bool dormida() const { return m_dormida; } int bateria() const { return m_bat; } bool cargando() const { return m_carga; } bool red() const { return m_red; } bool mayus() const { return m_mayus; }
    Q_INVOKABLE void prueba(const QString &clave); Q_INVOKABLE void entra(); Q_INVOKABLE void otro() {} Q_INVOKABLE void energia(const QString &que); Q_INVOKABLE void miraMayus();
Q_SIGNALS:
    void estadoCambia(); void mayusCambia(); void bien(); void mal(const QString &texto); void despierta(); void dormidaCambia();
private:
    void acaba(bool si, const QString &dicho); void mira(); void vigilaReloj(); void miraSueno();
    bool m_ocupado = false, m_pasa = false, m_h24 = false, m_carga = false, m_red = false, m_mayus = false, m_dormida = false; int m_bat = -1, m_reloj = -1; QByteArray m_usuario; QString m_nombre;
};
void apuntaSueno();
void sinFallos();   // borra la cuenta de fallos que lleva hyper-bloqueo-cuadro
