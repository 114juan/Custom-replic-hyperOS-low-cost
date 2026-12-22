// Distribuciones de teclado y atajos (los de programas y los de ventanas)
#pragma once
#include <QObject>
#include <QVariant>
#include <QWindow>
class Teclado : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList activas MEMBER act NOTIFY cambia)              // [{id, nombre}] distribuciones en uso
    Q_PROPERTY(bool delSistema MEMBER sis NOTIFY cambia) Q_PROPERTY(QVariantList atajos MEMBER ats NOTIFY atajosCambian) Q_PROPERTY(bool capturando MEMBER cap NOTIFY capturaCambia)
public:
    static Teclado *uno();
    Q_INVOKABLE QVariantList distribuciones(const QString &busca);         // [{id, nombre}]
    Q_INVOKABLE void ponActivas(const QStringList &ids); Q_INVOKABLE void usaSistema(); Q_INVOKABLE void relee(); Q_INVOKABLE void releeAtajos();
    Q_INVOKABLE QString legible(const QString &tecla) const;               // <Primary><Alt>t -> Ctrl + Alt + T
    Q_INVOKABLE void ponAtajo(const QString &vieja, const QString &nueva, const QString &orden); Q_INVOKABLE void quitaAtajo(const QString &tecla); Q_INVOKABLE QString ocupada(const QString &tecla, const QString &salvo) const;
    Q_INVOKABLE void captura(QWindow *w, bool v);                          // toma el teclado para que los atajos no salten mientras se elige uno
    bool eventFilter(QObject *o, QEvent *e) override;
Q_SIGNALS:
    void cambia(); void atajosCambian(); void capturaCambia(); void tecla(const QString &t); void cancelada();
private:
    Teclado(); void carga(); QVariantList act, ats, todas; bool sis = true, cap = false; QWindow *ven = nullptr;
};
