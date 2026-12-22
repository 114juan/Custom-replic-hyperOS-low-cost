// Habla con LightDM. En ensayo (HYPER_ENSAYO=1) no toca nada: la clave buena es «hola»
#pragma once
#include <QObject>
#include <QString>
typedef struct _LightDMGreeter LightDMGreeter;
class Entrada : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString nombre READ nombre NOTIFY usuarioCambia)
    Q_PROPERTY(int cuantos READ cuantos CONSTANT)
    Q_PROPERTY(int bateria READ bateria NOTIFY estadoCambia)
    Q_PROPERTY(bool cargando READ cargando NOTIFY estadoCambia)
    Q_PROPERTY(bool red READ red NOTIFY estadoCambia)
    Q_PROPERTY(bool mayus READ mayus NOTIFY mayusCambia)
    Q_PROPERTY(bool h24 READ h24 NOTIFY usuarioCambia)
public:
    explicit Entrada(bool ensayo);
    bool conecta();
    QString nombre() const { return m_nombre; } int cuantos() const { return m_usuarios.size(); }
    bool h24() const;   // la hora como la eligio esa persona en Ajustes
    int bateria() const { return m_bat; } bool cargando() const { return m_carga; } bool red() const { return m_red; } bool mayus() const { return m_mayus; }
    Q_INVOKABLE void prueba(const QString &clave); Q_INVOKABLE void entra(); Q_INVOKABLE void otro(); Q_INVOKABLE void energia(const QString &que); Q_INVOKABLE void miraMayus();
Q_SIGNALS:
    void usuarioCambia(); void estadoCambia(); void mayusCambia(); void bien(); void mal(const QString &texto);
private:
    void empieza(); void pide(); void acaba(); void dice(const QString &t); void pon(int i); void mira();
    LightDMGreeter *g = nullptr; bool m_ensayo, m_pide = false, m_enviada = false, m_hay = false, m_carga = false, m_red = false, m_mayus = false; int m_bat = -1, m_i = 0;
    QString m_usuario, m_nombre, m_sesion, m_clave, m_dicho; QStringList m_usuarios, m_nombres, m_sesiones;
};
