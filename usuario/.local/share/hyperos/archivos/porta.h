// Lector del portapapeles en su propio hilo y con su propia conexion X.
// QClipboard pregunta al dueño desde el hilo que dibuja y espera hasta 5 s por cada formato: si el dueño no contesta
// (xfce4-clipman se queda bloqueado a veces) la ventana entera se congela. Aqui la espera nunca toca la interfaz.
#pragma once
#include <QByteArray>
#include <QStringList>
#include <QThread>
#include <atomic>
class Porta : public QThread { Q_OBJECT
public:
    explicit Porta(QObject *p); ~Porta() override; void pideImagen();
Q_SIGNALS:
    void leido(const QStringList &rutas, bool cortar, bool imagen, bool bien); // bien = el dueño contesto
    void imagen(const QByteArray &datos, const QString &ext);                   // vacio: no la entrego
protected:
    void run() override;
private:
    int ojo; std::atomic<bool> fin{false}, quiere{false};
};
