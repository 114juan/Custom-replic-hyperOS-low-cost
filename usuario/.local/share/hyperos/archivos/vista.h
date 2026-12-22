// Lo que se ve en una pestana: la lista, su orden, la seleccion y la colocacion en pantalla.
// Solo existen tantos elementos graficos como caben; al desplazarse se reutilizan (casilla = orden % numero de casillas).
#pragma once
#include "entrada.h"
#include <QAbstractListModel>
#include <QElapsedTimer>
#include <QFileSystemWatcher>
#include <QRectF>
#include <QTimer>
#include <QVariant>
#include <QtQml/qqmlregistration.h>
class Cabezas : public QAbstractListModel { // titulos de grupo a la vista
    Q_OBJECT
public:
    struct C { int g = -1; QString titulo; int n = 0; qreal y = 0; bool plegado = false; bool operator==(const C &) const = default; };
    using QAbstractListModel::QAbstractListModel; int rowCount(const QModelIndex & = {}) const override { return 9; } QVariant data(const QModelIndex &i, int r) const override; QHash<int, QByteArray> roleNames() const override; void pon(const QVector<C> &v); C c[9];
};
class Vista : public QAbstractListModel {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString modo READ modo NOTIFY cambiaLugar) Q_PROPERTY(QString ruta READ ruta NOTIFY cambiaLugar) Q_PROPERTY(QString titulo READ titulo NOTIFY cambiaLugar) Q_PROPERTY(QVariantList migas READ migas NOTIFY cambiaLugar)
    Q_PROPERTY(bool cargando READ cargando NOTIFY cambiaCarga) Q_PROPERTY(QString error READ error NOTIFY cambiaCarga) Q_PROPERTY(int total READ total NOTIFY cambiaTotal) Q_PROPERTY(QAbstractListModel *cabezas READ cabezas CONSTANT)
    Q_PROPERTY(qreal ancho READ ancho WRITE ponAncho NOTIFY cambiaMedida) Q_PROPERTY(qreal alto READ alto WRITE ponAlto NOTIFY cambiaMedida) Q_PROPERTY(qreal y READ y WRITE ponY NOTIFY cambiaY) Q_PROPERTY(qreal fondo READ fondo NOTIFY cambiaMedida)
    Q_PROPERTY(qreal celdaW READ celdaW NOTIFY cambiaMedida) Q_PROPERTY(qreal celdaH READ celdaH NOTIFY cambiaMedida) Q_PROPERTY(int estilo READ estilo WRITE ponEstilo NOTIFY cambiaMedida) Q_PROPERTY(int icono READ icono NOTIFY cambiaMedida)
    Q_PROPERTY(int cursor READ cursor NOTIFY cambiaCursor) Q_PROPERTY(QRectF marco READ marco NOTIFY cambiaCursor) Q_PROPERTY(int nSel READ nSel NOTIFY cambiaSel) Q_PROPERTY(QString resumen READ resumen NOTIFY cambiaSel) Q_PROPERTY(bool cursorSel READ cursorSel NOTIFY cambiaSel)
    Q_PROPERTY(QString filtro READ filtro WRITE ponFiltro NOTIFY cambiaFiltro) Q_PROPERTY(qreal f READ f WRITE ponF NOTIFY cambiaF)
public:
    enum R { Idx = Qt::UserRole, Nombre, Corto, Sub, Sub2, Icono, Mini, Sel, Cortado, Oculto, Dir, Sale, X, Y, Dx, Dy, Nuevo, Vez };
    explicit Vista(QObject *p = nullptr); ~Vista() override;
    int rowCount(const QModelIndex & = {}) const override { return int(cas.size()); } QVariant data(const QModelIndex &i, int r) const override; QHash<int, QByteArray> roleNames() const override;
    QString modo() const { return mo; } QString ruta() const { return ru; } QString titulo() const; QVariantList migas() const; bool cargando() const { return carga; } QString error() const { return er; } int total() const { return int(d.size()); } QAbstractListModel *cabezas() { return &cab; }
    qreal ancho() const { return w; } void ponAncho(qreal v); qreal alto() const { return h; } void ponAlto(qreal v); qreal y() const { return yy; } void ponY(qreal v); qreal fondo() const { return total_; } qreal celdaW() const { return cw; } qreal celdaH() const { return ch; }
    int estilo() const { return es; } void ponEstilo(int v); int icono() const { return ic; } int cursor() const { return cu; } QRectF marco() const; int nSel() const { return ns; } QString resumen() const; bool cursorSel() const { return cu >= 0 && cu < s.size() && s[cu]; } QString filtro() const { return fi; } void ponFiltro(const QString &v); qreal f() const { return ff; } void ponF(qreal v) { ff = v; Q_EMIT cambiaF(); }
    Q_INVOKABLE void abre(const QString &modo, const QString &ruta, const QString &elige = {}); Q_INVOKABLE void recarga(); Q_INVOKABLE void busca(const QString &texto); Q_INVOKABLE void elige(const QString &ruta); Q_INVOKABLE bool eligeVarios(const QStringList &rutas);
    Q_INVOKABLE void pulsa(int i, int mods); Q_INVOKABLE int mueve(int dx, int dy, int mods); Q_INVOKABLE int salta(const QString &que, int mods); Q_INVOKABLE int letra(const QString &l); Q_INVOKABLE int en(qreal x, qreal y) const; Q_INVOKABLE QRectF rect(int i) const;
    Q_INVOKABLE void marcaBanda(qreal x, qreal y, qreal x2, qreal y2, bool sumar); Q_INVOKABLE void iniciaBanda(); Q_INVOKABLE void todo(bool si); Q_INVOKABLE void invierte(); Q_INVOKABLE QStringList rutas() const; Q_INVOKABLE QVariantList items() const; Q_INVOKABLE QVariantMap dato(int i) const; Q_INVOKABLE void pliega(int g); Q_INVOKABLE void marcaSale();
Q_SIGNALS:
    void cambiaLugar(); void cambiaCarga(); void cambiaTotal(); void cambiaMedida(); void cambiaY(); void cambiaCursor(); void cambiaSel(); void cambiaFiltro(); void cambiaF(); void cargado(bool lugarNuevo); void acomoda();
private:
    struct G { QString clave, titulo; int ini = 0, n = 0, ordIni = 0; bool plegado = false; qreal y = 0, alto = 0; };
    QString mo = "carpeta", ru, er, fi, tx, pideElige; QSet<QString> pideVarios; bool carga = false, lugarNuevo = true; Lista todoD, d; QVector<bool> s, base; QSet<QString> sale, plegados; QVector<G> gr; Cabezas cab;
    qreal w = 0, h = 0, yy = 0, total_ = 0, cw = 1, ch = 60, mx = 0, ff = 0; int es = 0, cols = 1, ic = 36, cu = -1, an = -1, ns = 0; qint64 ts = 0; QVector<int> cas; QVector<QPointF> des; QVector<bool> nue; int primero = 0;
    std::shared_ptr<std::atomic<bool>> para; quint64 gen = 0; QFileSystemWatcher ojo; QTimer pausa, reloj; QString pre; QElapsedTimer tl; bool agrupa() const { return mo != "carpeta" && mo != "busca" && mo != "fav"; }
    void pon(Lista l, const QString &error, bool nuevo, bool anima); void ordena(Lista &l) const; void filtra(); void agrupaTodo(); void mide(); void coloca(bool todo); void anima(const QHash<QString, QPointF> &antes); QHash<QString, QPointF> visibles() const; int grupoDe(int i) const; int ordDe(int i) const; void cuentaHijos(); void sumaSel(); void ponCursor(int i); void rango(int a, int b, bool limpia); QString fechaTexto(qint64 f, bool corta) const; void celdas();
};
