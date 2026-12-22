// Motor de archivos: copiar, mover, papelera, borrar, comprimir. Sin interfaz: se prueba aparte en pruebas/.
// Reglas: nunca sobrescribe sin preguntar, copia a un temporal y renombra al final, no sigue enlaces al borrar,
// y al mover entre discos solo borra el original cuando la copia ya esta guardada y comprobada.
#pragma once
#include <QString>
#include <QStringList>
#include <QVector>
#include <atomic>
#include <functional>
#include <sys/stat.h>

namespace ops {
enum Resp { Reemplazar, Omitir, Ambos, Cancelar };
struct Conflicto { QString origen, destino; bool origenDir = false, destinoDir = false, puede = true; qint64 tamO = 0, tamD = 0, fO = 0, fD = 0; };
struct Par { QString a, b, info; };

class Trabajo {
public:
    std::atomic<bool> cancelar{false};
    // devuelve la respuesta del usuario; paraTodos la aplica al resto de conflictos del mismo tipo
    std::function<Resp(const Conflicto &, bool *paraTodos)> pregunta;
    std::function<void(qint64 hecho, qint64 total, const QString &actual)> avance;

    QStringList errores; int omitidos = 0; bool fundido = false; // fundido: hubo mezcla o reemplazo, no se puede deshacer
    QVector<Par> hechos;                                         // a -> b de cada elemento pedido
    qint64 hecho = 0, total = 0; int nArchivos = 0;

    void copia(const QStringList &rutas, const QString &destino);
    void mueve(const QStringList &rutas, const QString &destino);
    void mueveA(const QVector<Par> &pares);            // rutas finales exactas (deshacer, restaurar)
    void papelera(const QStringList &rutas);
    void borra(const QStringList &rutas);
    void restaura(const QVector<Par> &items);          // a = en la papelera, b = original, info = .trashinfo
    void comprime(const QStringList &rutas, const QString &destino, const QString &nombre);
    void extrae(const QString &archivo, const QString &destino);

private:
    struct Copiado { QByteArray src, dst; struct stat s; bool dir; };
    QVector<Copiado> copiados; bool registra = false; int respArch = -1, respDir = -1; QByteArray actual; qint64 ultimo = 0;
    void mide(const QByteArray &r); void informa(bool ya = false);
    void falla(const QByteArray &r, const QString &que, int e = 0);
    Resp decide(const QByteArray &s, const QByteArray &d, const struct stat &a, const struct stat &b);
    bool resuelve(const QByteArray &s, QByteArray &d, const struct stat &a, bool &reemplaza, bool &funde);
    int contenido(const QByteArray &s, const QByteArray &d, const struct stat &a, bool reemplaza);
    bool copiaArbol(const QByteArray &s, QByteArray &d);
    bool mueveUno(const QByteArray &s, QByteArray &d);
    bool borraEn(int dirfd, const QByteArray &nombre, dev_t dev, const QByteArray &ruta);
    bool prohibido(const QByteArray &r, const char *verbo);
    bool dentro(const QByteArray &s, const QByteArray &destDir);
    bool corre(const QStringList &args, const QString &dir, const QString &vigila, QString *salida);
};

bool protegida(const QString &ruta);                   // solo consulta: true si no se debe mover, borrar ni renombrar
QString nombreLibre(const QString &ruta);              // "a.txt" -> "a (2).txt" si ya existe
QString renombra(const QString &ruta, const QString &nuevo, QString *final); // "" si bien; nunca pisa
QString creaCarpeta(const QString &dir, const QString &nombre, QString *final);
QString creaArchivo(const QString &dir, const QString &nombre, QString *final);
struct EnPapelera { QString archivo, info, original; qint64 fecha = 0; };
QVector<EnPapelera> listaPapelera(const QStringList &volumenes);
QStringList separaExt(const QString &nombre);          // {base, ".tar.gz"}
qint64 tamano(const QString &ruta, std::atomic<bool> *para, int *n); // recursivo, sin seguir enlaces ni cambiar de disco
}
