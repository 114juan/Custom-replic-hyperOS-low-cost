// Bluetooth a traves de BlueZ
#pragma once
#include <gio/gio.h>
#include <QObject>
#include <QTimer>
#include <QVariant>
class Bt : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool hay MEMBER hayA NOTIFY cambia) Q_PROPERTY(bool parado MEMBER para NOTIFY cambia) Q_PROPERTY(bool encendido MEMBER on NOTIFY cambia) Q_PROPERTY(QString nombre MEMBER nom NOTIFY cambia) Q_PROPERTY(bool visible MEMBER vis NOTIFY cambia) Q_PROPERTY(bool buscando MEMBER busca NOTIFY cambia) Q_PROPERTY(bool listo MEMBER listo NOTIFY cambia)
    Q_PROPERTY(QVariantList conectados MEMBER con NOTIFY cambia) Q_PROPERTY(QVariantList guardados MEMBER gua NOTIFY cambia) Q_PROPERTY(QVariantList disponibles MEMBER dis NOTIFY cambia) Q_PROPERTY(QString resumen READ resumen NOTIFY cambia)
public:
    static Bt *uno(); QString resumen() const;
    Q_INVOKABLE void mira(bool pagina); Q_INVOKABLE void enciende(bool v); Q_INVOKABLE void renombra(const QString &n); Q_INVOKABLE void ponVisible(bool v);
    Q_INVOKABLE void conecta(const QString &ruta); Q_INVOKABLE void desconecta(const QString &ruta); Q_INVOKABLE void empareja(const QString &ruta); Q_INVOKABLE void olvida(const QString &ruta); Q_INVOKABLE void busca_(bool v);
    Q_INVOKABLE void responde(bool si, const QString &codigo = {});         // contesta a lo que pregunta el agente
    void pregunta(GDBusMethodInvocation *inv, const QString &tipo, const QString &ruta, const QString &codigo);
Q_SIGNALS:
    void cambia(); void pide(const QString &tipo, const QString &nombre, const QString &codigo); void noPide();   // tipo: confirma, muestra, codigo, permiso
private:
    Bt(); void base(bool v); void lee(); void monta(); void inventa(); void agente(bool v); void ocupado(const QString &r, const QString &t); QString nombreDe(const QString &r) const;
    bool para = false, quiere = false, hayA = false, on = false, vis = false, busca = false, listo = false, pagina = false, leyendo = false, otra = false, buscoYo = false; QString nom, ad; QVariantList con, gua, dis; QVariantMap obj, tarea; guint sen = 0, regA = 0; QTimer pronto; GDBusMethodInvocation *inv = nullptr; QString invTipo;
};
