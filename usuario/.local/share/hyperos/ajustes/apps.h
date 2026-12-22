// Aplicaciones instaladas, predeterminadas y arranque automatico
#pragma once
#include <QObject>
#include <QVariant>
class Apps : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList lista MEMBER lis NOTIFY cambia) Q_PROPERTY(QVariantList arranque MEMBER arr NOTIFY arranqueCambia) Q_PROPERTY(QVariantList papeles MEMBER pap NOTIFY papelesCambian)
public:
    static Apps *uno();
    Q_INVOKABLE void relee(); Q_INVOKABLE void releeArranque(); Q_INVOKABLE void releePapeles();
    Q_INVOKABLE QVariantMap ficha(const QString &id); Q_INVOKABLE void abre(const QString &id);
    Q_INVOKABLE QVariantList candidatas(const QString &papel) const; Q_INVOKABLE void predetermina(const QString &papel, const QString &id);
    Q_INVOKABLE void ponArranque(const QString &id, bool v); Q_INVOKABLE bool arranca(const QString &id) const; Q_INVOKABLE void anadeArranque(const QString &id);
Q_SIGNALS:
    void cambia(); void arranqueCambia(); void papelesCambian(); void paquete(const QString &id, const QString &texto);
private:
    QVariantList lis, arr, pap;
};
