// Lo comun: modo ensayo, unica puerta por la que se escribe algo, programas externos y recuerdos propios
#pragma once
#include <QObject>
#include <QStringList>
#include <QVariant>
#include <functional>
bool ensayo();   // HYPER_ENSAYO=1: nada se escribe, solo se anota
bool simula();   // en ensayo se inventan redes y dispositivos (con HYPER_LECTURA=1 se leen los reales, sin escribir)
void anota(const QString &que);
void escribe(const QString &que, const std::function<void()> &f);   // TODO lo que cambie el equipo pasa por aqui
void corre(const QString &prog, const QStringList &args, std::function<void(int, const QString &)> fin = {});
QString llano(const QString &s);                                      // sin tildes ni mayusculas
class Nucleo : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool visible READ visible WRITE ponVisible NOTIFY visibleCambia)   // hay ventana a la vista
    Q_PROPERTY(bool ensayo READ enEnsayo CONSTANT)
public:
    static Nucleo *uno();
    bool enEnsayo() const { return ensayo(); }
    bool visible() const { return vis; } void ponVisible(bool v);
    Q_INVOKABLE QVariant recuerdo(const QString &k, const QVariant &d) const; Q_INVOKABLE void recuerda(const QString &k, const QVariant &v);
    Q_INVOKABLE QString llano(const QString &s) const { return ::llano(s); }
    Q_INVOKABLE void lanza(const QString &orden);                          // abre otro programa
    Q_INVOKABLE bool hay(const QString &programa) const;
    void avisa(const QString &t, bool error = false) { Q_EMIT aviso(t, error); }
    Q_INVOKABLE void recorta();                                           // devuelve al sistema la memoria que sobra
    void quizaSal();                                                      // sin ventanas espera 3 minutos y termina
Q_SIGNALS:
    void visibleCambia(); void aviso(const QString &texto, bool error);
private:
    bool vis = false;
};
