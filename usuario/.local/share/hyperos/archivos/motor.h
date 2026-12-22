// Lo comun a todas las ventanas: operaciones en segundo plano, portapapeles, lugares, favoritos y ajustes
#pragma once
#include "entrada.h"
#include "operaciones.h"
#include <QMutex>
#include <QObject>
#include <QSemaphore>
#include <QSet>
#include <QSettings>
#include <QUrl>
#include <QVariant>
#include <QtQml/qqmlregistration.h>
class QQuickItem;
class Tarea : public QObject { // una operacion en marcha, para la tarjeta de progreso
    Q_OBJECT
    Q_PROPERTY(QString titulo MEMBER titulo CONSTANT) Q_PROPERTY(QString detalle MEMBER detalle NOTIFY cambia) Q_PROPERTY(qreal progreso MEMBER progreso NOTIFY cambia) Q_PROPERTY(bool parando MEMBER parando NOTIFY cambia) Q_PROPERTY(int estado MEMBER estado NOTIFY cambia) // 0 en marcha, 1 bien, 2 cancelada o con fallos
public:
    using QObject::QObject; QString titulo, detalle; qreal progreso = -1; bool parando = false; int estado = 0; std::shared_ptr<ops::Trabajo> t; qint64 desde = 0;
    Q_INVOKABLE void cancela();
Q_SIGNALS: void cambia();
};
class Motor : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList lugares READ lugares NOTIFY cambiaLugares) Q_PROPERTY(QVariantList discos READ discos NOTIFY cambiaLugares)
    Q_PROPERTY(QList<QObject *> tareas READ tareas NOTIFY cambiaTareas) Q_PROPERTY(bool hayPegar READ hayPegar NOTIFY cambiaPortapapeles)
    Q_PROPERTY(bool hayDeshacer READ hayDeshacer NOTIFY cambiaDeshacer) Q_PROPERTY(QString casa MEMBER casa CONSTANT)
    Q_PROPERTY(bool ocultos READ ocultos WRITE ponOcultos NOTIFY cambiaAjustes) Q_PROPERTY(QString orden READ orden WRITE ponOrden NOTIFY cambiaAjustes) Q_PROPERTY(bool baja READ baja WRITE ponBaja NOTIFY cambiaAjustes)
    Q_PROPERTY(qreal zoom READ zoom WRITE ponZoom NOTIFY cambiaAjustes)
public:
    explicit Motor(QObject *p = nullptr); static Motor *uno();
    QString casa; std::shared_ptr<const Lista> indice(bool nuevo, std::atomic<bool> *para); QSet<QString> cortados;
    QVariantList lugares() const; QVariantList discos() const; QList<QObject *> tareas() const; bool hayPegar() const { return !pr.isEmpty() || pi; } bool hayDeshacer() const { return !pila.isEmpty(); }
    bool ocultos() const { return oc; } void ponOcultos(bool v); QString orden() const { return ord; } void ponOrden(const QString &v); bool baja() const { return bj; } void ponBaja(bool v); qreal zoom() const { return zm; } void ponZoom(qreal v);
    QStringList favoritos() const; QStringList volumenes() const;
    // ajustes
    Q_INVOKABLE QVariant ajuste(const QString &k, const QVariant &def) const; Q_INVOKABLE void guarda(const QString &k, const QVariant &v);
    // operaciones
    Q_INVOKABLE void copiar(const QStringList &r, bool cortar); Q_INVOKABLE void pegar(const QString &destino); Q_INVOKABLE void suelta(const QList<QUrl> &u, const QString &destino, int mods, bool interno);
    Q_INVOKABLE void papelera(const QStringList &r); Q_INVOKABLE void borrar(const QStringList &r); Q_INVOKABLE void restaurar(const QVariantList &items); Q_INVOKABLE void vaciar(); Q_INVOKABLE int enPapelera() const;
    Q_INVOKABLE QString renombrar(const QString &ruta, const QString &nuevo); Q_INVOKABLE QString crear(const QString &dir, bool carpeta, const QString &nombre);
    Q_INVOKABLE void comprimir(const QStringList &r, const QString &dir, const QString &nombre); Q_INVOKABLE void extraer(const QString &r, const QString &dir); Q_INVOKABLE void deshacer();
    Q_INVOKABLE void responde(int resp, bool todos); Q_INVOKABLE void quizaSal();
    // abrir
    Q_INVOKABLE void abrir(const QString &ruta); Q_INVOKABLE QVariantList apps(const QString &ruta, bool todas) const; Q_INVOKABLE void abrirCon(const QString &id, const QStringList &r, bool siempre); Q_INVOKABLE void terminal(const QString &dir); Q_INVOKABLE void copiarTexto(const QString &t);
    // discos, favoritos, detalles
    Q_INVOKABLE void montar(const QString &id); Q_INVOKABLE void expulsar(const QString &id, const QString &nombre); Q_INVOKABLE void favorito(const QString &ruta); Q_INVOKABLE bool esFavorito(const QString &ruta) const;
    Q_INVOKABLE QVariantMap espacio(const QString &ruta) const; Q_INVOKABLE QVariantMap propiedades(const QStringList &r); Q_INVOKABLE void mide(const QStringList &r); Q_INVOKABLE void paraMedida(); Q_INVOKABLE QString texto(const QString &ruta) const;
    // fotos: las de la carpeta, en orden de nombre, y cual es la pedida
    Q_INVOKABLE QVariantMap fotos(const QString &ruta) const; Q_INVOKABLE QString medidas(const QString &ruta) const; Q_INVOKABLE void muestra(const QString &ruta);
    Q_INVOKABLE bool esDir(const QString &r) const; Q_INVOKABLE QString completa(const QString &t) const; Q_INVOKABLE void arrastra(QQuickItem *it, const QStringList &r, const QString &icono); Q_INVOKABLE QStringList separa(const QString &n) const { return ops::separaExt(n); } Q_INVOKABLE QString tam(double b) const { return tamTexto(qint64(b)); }
Q_SIGNALS:
    void cambiaLugares(); void cambiaTareas(); void cambiaPortapapeles(); void cambiaDeshacer(); void cambiaAjustes(); void archivosCambiados(); void conflicto(const QVariantMap &c); void sinConflicto();
    void aviso(const QString &texto, const QString &icono, bool deshacer); void sinApp(const QString &ruta); void medido(const QString &texto, bool fin); void montado(const QString &ruta); void nuevas(const QStringList &rutas, const QString &destino); void nueva(const QString &ruta); void quierePestana(const QStringList &rutas); void quiereVer(const QStringList &rutas);
private:
    struct Deshecho { int tipo; QVector<ops::Par> p; QString texto; QStringList ids; }; // 0 mover, 1 copiar/crear, 2 papelera
    QSettings aj; bool oc, bj; QString ord; qreal zm; QList<Tarea *> ts; QVector<Deshecho> pila; void olvida(); QMutex turno; QSemaphore espera; std::atomic<bool> hayPregunta{false}; ops::Resp resp = ops::Omitir; bool respTodos = false; ops::Trabajo *preguntando = nullptr;
    QMutex mi; std::shared_ptr<const Lista> ind; qint64 cuandoInd = 0; std::shared_ptr<std::atomic<bool>> midiendo; mutable QSet<QString> marcados;
    void lanza(const QString &titulo, std::function<void(ops::Trabajo &)> f, std::function<void(ops::Trabajo &)> fin); void trae(const QStringList &r, const QString &destino, bool mover, bool cortado = false); void ponPortapapeles(const QStringList &r, bool cortar); void ponCopiado(const QStringList &r, bool cortar, bool imagen); void guardaImagen(const QByteArray &d, const QString &ext); class Porta *porta; QStringList pr; bool pc = false, pi = false, pegando = false; QString dondeImagen; /* lo copiado: rutas, si es para mover, si es una imagen */ void apunta(int tipo, const QVector<ops::Par> &p, const QString &t);
};
