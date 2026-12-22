// Brillo, modo lectura (gamma de XRandR), resolucion y frecuencia
#pragma once
#include <QObject>
#include <QTimer>
#include <QVariant>
class Pantalla : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool hayBrillo MEMBER hayB NOTIFY cambia) Q_PROPERTY(double brillo READ brillo WRITE ponBrillo NOTIFY cambia)
    Q_PROPERTY(bool lectura READ lectura WRITE ponLectura NOTIFY cambia) Q_PROPERTY(double calidez READ calidez WRITE ponCalidez NOTIFY cambia)     // 0 suave .. 1 muy calido
    Q_PROPERTY(QString salida MEMBER sal NOTIFY cambia) Q_PROPERTY(QVariantList modos MEMBER mods NOTIFY cambia) Q_PROPERTY(QString modo MEMBER modo NOTIFY cambia) Q_PROPERTY(double hz MEMBER hz NOTIFY cambia) Q_PROPERTY(int cuenta MEMBER cuenta NOTIFY cuentaCambia)
public:
    static Pantalla *uno();
    double brillo() const { return br; } void ponBrillo(double v); bool lectura() const { return lec; } void ponLectura(bool v); double calidez() const { return cal; } void ponCalidez(double v);
    Q_INVOKABLE void relee(); Q_INVOKABLE void prueba(const QString &modo, double hz); Q_INVOKABLE void conserva(); Q_INVOKABLE void revierte(); // la prueba dura 15 s y vuelve sola
    static bool reaplica(bool apaga = false);                                                // «hyper-ajustes --color»: repone el tono guardado sin abrir ventana
Q_SIGNALS:
    void cambia(); void cuentaCambia();
private:
    Pantalla(); void aplicaGamma(bool suave); void mandaBrillo(); void pon(const QString &m, double h); void leeModos();
    bool hayB = false, lec = false, enCurso = false; double br = .5, cal = .5, hz = 0, hzA = 0, pide = -1; QString sal, modo, modoA; QVariantList mods; int cuenta = 0; QTimer reloj, junta;
};
