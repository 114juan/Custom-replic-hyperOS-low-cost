// Datos del equipo, fecha y hora, corriente y fondos de pantalla
#pragma once
#include <QObject>
#include <QVariant>
#include <QVariantAnimation>
class Sistema : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString zona MEMBER zon NOTIFY horaCambia) Q_PROPERTY(bool horaAuto MEMBER ntp NOTIFY horaCambia) Q_PROPERTY(bool puedeAuto MEMBER can NOTIFY horaCambia) Q_PROPERTY(bool enchufado MEMBER enc NOTIFY corrienteCambia) Q_PROPERTY(QVariantList fondos MEMBER fon NOTIFY fondosCambian) Q_PROPERTY(QString fondo READ fondo NOTIFY fondoCambia)
public:
    static Sistema *uno();
    Q_INVOKABLE QVariantMap equipo() const;                                 // «Acerca de»
    Q_INVOKABLE QVariantMap uso() const;                                    // memoria, disco y tiempo encendido
    Q_INVOKABLE QVariantList idioma() const;
    Q_INVOKABLE void releeHora(); Q_INVOKABLE void ponHoraAuto(bool v); Q_INVOKABLE void ponZona(const QString &z); Q_INVOKABLE QVariantList zonas(const QString &busca) const; Q_INVOKABLE QString zonaLegible(const QString &z) const; Q_INVOKABLE void ponHora(int ano, int mes, int dia, int h, int m);
    Q_INVOKABLE void releeCorriente();
    Q_INVOKABLE void releeFondos(); QString fondo() const; Q_INVOKABLE void ponFondo(const QString &ruta); Q_INVOKABLE int ajusteFondo() const; Q_INVOKABLE void ponAjusteFondo(int estilo);
Q_SIGNALS:
    void horaCambia(); void corrienteCambia(); void fondosCambian(); void fondoCambia();
private:
    Sistema(); QStringList monitores() const; QString zon; bool ntp = false, can = true, enc = true; QVariantList fon;
};
