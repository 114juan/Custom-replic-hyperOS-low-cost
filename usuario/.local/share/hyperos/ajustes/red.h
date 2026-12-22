// Wi-Fi, cable y VPN a traves de NetworkManager
#pragma once
#include <QHash>
#include <QObject>
#include <QTimer>
#include <QVariant>
class Red : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool hay READ hay NOTIFY cambia) Q_PROPERTY(bool activo READ activo NOTIFY cambia) Q_PROPERTY(bool bloqueado MEMBER bloq NOTIFY cambia) Q_PROPERTY(bool buscando MEMBER busca NOTIFY buscandoCambia)
    Q_PROPERTY(QVariantMap conectada MEMBER con NOTIFY cambia) Q_PROPERTY(QVariantList guardadas MEMBER gua NOTIFY cambia) Q_PROPERTY(QVariantList disponibles MEMBER dis NOTIFY cambia) Q_PROPERTY(QVariantList memoria MEMBER mem NOTIFY cambia)
    Q_PROPERTY(QVariantList cables MEMBER cab NOTIFY cambia) Q_PROPERTY(QVariantList vpns MEMBER vpn NOTIFY cambia) Q_PROPERTY(QString resumen READ resumen NOTIFY cambia) Q_PROPERTY(bool listo MEMBER listo NOTIFY cambia)
public:
    static Red *uno();
    bool hay() const { return hayW; } bool activo() const { return act; } QString resumen() const;
    Q_INVOKABLE void mira(bool pagina);                                    // la pagina de redes esta a la vista
    Q_INVOKABLE void actualiza();
    Q_INVOKABLE void enciende(bool v); Q_INVOKABLE void conecta(const QVariantMap &red, const QString &clave); Q_INVOKABLE void conectaOculta(const QString &ssid, const QString &seg, const QString &clave);
    Q_INVOKABLE void desconecta(); Q_INVOKABLE void olvida(const QVariantMap &red); Q_INVOKABLE QVariantList detalles() const; Q_INVOKABLE void cancela();
Q_SIGNALS:
    void cambia(); void buscandoCambia(); void resultado(const QString &ssid, bool ok, const QString &motivo);
private:
    Red(); void base(bool v); void lee(); void monta(); void inventa(); void escanea(bool seVe = true); void fallo(const QString &m); void anade(const QString &ssid, const QString &seg, const QString &clave, const QString &ap, bool oculta);
    bool hayW = false, act = false, bloq = false, busca = false, listo = false, leyendo = false, otra = false, pagina = false; QVariantMap con; QVariantList gua, dis, mem, cab, vpn;
    QVariantMap obj; QHash<QString, QVariantMap> cfg; QString disp; unsigned sBase = 0, sTodo = 0; QTimer pronto, luego, rueda, finBusca;
    struct { QString ssid, con, act; bool nueva = false, vista = false; } pend; int fase = 0;   // fase: datos inventados
};
