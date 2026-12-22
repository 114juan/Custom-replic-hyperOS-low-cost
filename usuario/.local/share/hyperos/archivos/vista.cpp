#include "vista.h"
#include "motor.h"
#include <QCollator>
#include <QDate>
#include <QDateTime>
#include <QDir>
#include <QFileInfo>
#include <QTimer>
#include <QFontMetricsF>
#include <QGuiApplication>
#include <QLocale>
#include <QPointer>
#include <QThreadPool>
#include <algorithm>
#include <cmath>
static QThreadPool *pozo() { static QThreadPool *p = [] { auto *q = new QThreadPool; q->setMaxThreadCount(2); return q; }(); return p; }
static const QLocale &loc() { static const QLocale l(QLocale::Spanish, QLocale::Colombia); return l; }

QVariant Cabezas::data(const QModelIndex &i, int r) const { const C &x = c[i.row()]; switch (r) { case Qt::UserRole: return x.g; case Qt::UserRole + 1: return x.titulo; case Qt::UserRole + 2: return x.n; case Qt::UserRole + 3: return x.y; case Qt::UserRole + 4: return x.plegado; } return {}; }
QHash<int, QByteArray> Cabezas::roleNames() const { return {{Qt::UserRole, "g"}, {Qt::UserRole + 1, "titulo"}, {Qt::UserRole + 2, "n"}, {Qt::UserRole + 3, "gy"}, {Qt::UserRole + 4, "plegado"}}; }
void Cabezas::pon(const QVector<C> &v) { C n[9]; for (const C &x : v) n[x.g % 9] = x; for (int k = 0; k < 9; k++) if (!(n[k] == c[k])) { c[k] = n[k]; Q_EMIT dataChanged(index(k), index(k)); } }

Vista::Vista(QObject *p) : QAbstractListModel(p) {
    Motor *m = Motor::uno(); ru = m->casa; pausa.setSingleShot(true); pausa.setInterval(180); connect(&pausa, &QTimer::timeout, this, &Vista::recarga); connect(&ojo, &QFileSystemWatcher::directoryChanged, this, [this] { if (!pausa.isActive()) pausa.start(); });
    connect(m, &Motor::archivosCambiados, this, [this] { pausa.start(60); });
    connect(m, &Motor::cambiaPortapapeles, this, [this] { if (!cas.isEmpty()) Q_EMIT dataChanged(index(0), index(int(cas.size()) - 1), {Cortado}); });
    connect(m, &Motor::cambiaAjustes, this, [this] { const auto a = visibles(); const QString c = cu >= 0 && cu < d.size() ? d[cu].ruta : QString(); filtra(); if (!c.isEmpty()) for (int i = 0; i < d.size(); i++) if (d[i].ruta == c) { cu = an = i; break; } mide(); Q_EMIT cambiaCursor(); anima(a); });
    reloj.setInterval(60000); connect(&reloj, &QTimer::timeout, this, [this] { if (agrupa()) recarga(); }); reloj.start();
}
Vista::~Vista() { if (para) *para = true; }
QHash<int, QByteArray> Vista::roleNames() const { return {{Idx, "idx"}, {Nombre, "nombre"}, {Corto, "corto"}, {Sub, "sub"}, {Sub2, "sub2"}, {Icono, "icono"}, {Mini, "mini"}, {Sel, "sel"}, {Cortado, "cortado"}, {Oculto, "oculto"}, {Dir, "dir"}, {Sale, "sale"}, {X, "ix"}, {Y, "iy"}, {Dx, "dx"}, {Dy, "dy"}, {Nuevo, "nuevo"}, {Vez, "vez"}}; }
QString Vista::titulo() const {
    static const QHash<QString, QString> t{{"recientes", "Recientes"}, {"busca", "Buscar"}, {"doc", "Documentos"}, {"img", "Imágenes"}, {"vid", "Vídeos"}, {"mus", "Música"}, {"zip", "Comprimidos"}, {"fav", "Favoritos"}, {"cap", "Capturas"}, {"papelera", "Papelera"}};
    if (mo != "carpeta") return t.value(mo); if (ru == Motor::uno()->casa) return "Carpeta personal"; if (ru == "/") return "Sistema"; return QFileInfo(ru).fileName();
}
QVariantList Vista::migas() const {
    QVariantList l; if (mo != "carpeta") return l; const QString c = Motor::uno()->casa; QString r = ru; const bool en = r == c || r.startsWith(c + "/"); QString raiz = en ? c : QString("/"), nr = en ? "Carpeta personal" : "Sistema";
    if (!en) for (const QString &v : Motor::uno()->volumenes()) if (r == v || r.startsWith(v + "/")) { raiz = v; nr = QFileInfo(v).fileName(); }
    l << QVariantMap{{"nombre", nr}, {"ruta", raiz}}; QString a = raiz == "/" ? QString() : raiz; for (const QString &x : r.mid(raiz.size()).split('/', Qt::SkipEmptyParts)) { a += "/" + x; l << QVariantMap{{"nombre", x}, {"ruta", a}}; } return l;
}
static QString iconoDe(const Entrada &e) {
    if (e.dir) { static const QHash<QString, QString> g = [] { QHash<QString, QString> h; const QString c = Motor::uno()->casa; for (const QVariant &v : Motor::uno()->lugares()) { const auto m = v.toMap(); if (m["modo"] == "carpeta" && m["ruta"] != c) h[m["ruta"].toString()] = m["glifo"].toString(); }
            const QPair<const char *, const char *> k[] = {{"Documentos", "article"}, {"Imágenes", "image"}, {"Música", "music_note"}, {"Vídeos", "videocam"}, {"Escritorio", "desktop_windows"}}; for (auto &x : k) h[c + "/" + x.first] = x.second; return h; }(); const QString x = g.value(e.ruta); return x.isEmpty() ? "carpeta" : "carpeta." + x; }
    static const char *n[] = {"", "img", "vid", "aud", "zip", "pdf", "doc", "xls", "ppt", "txt", "cod", "eje", "fue", "iso", "otr"}; QString x = extDe(e.nombre).toUpper(); if (x.size() > 4) x = x.left(4); const bool letra = e.tipo == Texto || e.tipo == Codigo || e.tipo >= Ejecutable; return QString("hoja.") + n[e.tipo] + (letra && !x.isEmpty() ? "." + x : QString());
}
static bool conMini(const Entrada &e) { return !e.dir && e.tam > 0 && (e.tipo == Imagen || e.tipo == Video || e.tipo == Pdf); }
static QString idMini(const Entrada &e) { return QString::fromLatin1(QUrl::toPercentEncoding(e.ruta)) + "|" + QString::number(e.fecha) + "|" + QString::number(e.tipo); }
QString Vista::fechaTexto(qint64 f, bool corta) const { if (!f) return {}; const QDate q = QDateTime::fromSecsSinceEpoch(f).date(); return corta && q.year() == QDate::currentDate().year() ? q.toString("dd/MM") : q.toString("dd/MM/yyyy"); }
static QString hijosTexto(int n) { return n == -1 ? QString() : n == -2 ? "Sin acceso" : n == 1 ? "1 elemento" : QString("%1 elementos").arg(n); }
// dos lineas, y si no cabe recorta por el medio para que se vea la extension
static QString dosLineas(const QString &n, qreal an, const QFontMetricsF &m) { if (m.horizontalAdvance(n) <= an) return n; int k = 1; while (k < n.size() && m.horizontalAdvance(n.left(k + 1)) <= an) k++; if (k < n.size() && n[k - 1].isHighSurrogate()) k--; int c = k; for (int i = k; i > k * 2 / 3; i--) if (n[i - 1] == ' ' || n[i - 1] == '-' || n[i - 1] == '_') { c = i; break; } return n.left(c).trimmed() + "\n" + m.elidedText(n.mid(c), Qt::ElideMiddle, an); }
QVariant Vista::data(const QModelIndex &q, int r) const {
    const int k = q.row(); if (k < 0 || k >= cas.size()) return {}; const int i = cas[k]; if (r == Idx) return i; if (i < 0 || i >= d.size()) { switch (r) { case Sel: case Cortado: case Oculto: case Dir: case Sale: case Nuevo: return false; case X: case Y: case Dx: case Dy: return 0.0; case Vez: return 0; } return QString(); }
    const Entrada &e = d[i];
    switch (r) {
    case Nombre: return e.nombre; case Corto: { static const QFontMetricsF m = [] { QFont f("MiSans Latin"); f.setPixelSize(14); return QFontMetricsF(f); }(); return es == 1 ? dosLineas(e.nombre, cw - 18, m) : QString(); }
    case Sub: if (es == 0) { const QString a = fechaTexto(e.fecha, false), b = e.dir ? hijosTexto(e.hijos) : tamTexto(e.tam); QString t = b.isEmpty() ? a : a.isEmpty() ? b : a + "   |   " + b; if (mo == "busca" || mo == "papelera" || mo == "fav") { QString c = mo == "busca" ? e.extra : QFileInfo(mo == "papelera" ? e.extra : e.ruta).path(); const QString cs = Motor::uno()->casa; if (c == cs) c = "Carpeta personal"; else if (c.startsWith(cs + "/")) c = c.mid(cs.size() + 1); t += "   |   " + c; } return t; } return mo == "recientes" ? tamTexto(e.tam) : fechaTexto(e.fecha, true);
    case Sub2: return es == 0 ? QString() : mo == "recientes" ? e.extra : e.dir ? hijosTexto(e.hijos) : tamTexto(e.tam);
    case Icono: return iconoDe(e); case Mini: return conMini(e) ? idMini(e) : QString(); case Sel: return bool(s[i]); case Cortado: return !Motor::uno()->cortados.isEmpty() && Motor::uno()->cortados.contains(e.ruta); case Oculto: return e.oculto; case Dir: return e.dir; case Sale: return !sale.isEmpty() && sale.contains(e.ruta);
    case X: return rect(i).x(); case Y: return rect(i).y(); case Dx: return des[k].x(); case Dy: return des[k].y(); case Nuevo: return bool(nue[k]); case Vez: return (ordDe(i) - primero) / (es == 0 ? 1 : qMax(1, cols)); }
    return {};
}
// ---- carga
void Vista::abre(const QString &modo, const QString &ruta, const QString &el) {
    const bool nuevo = modo != mo || ruta != ru || lugarNuevo; mo = modo; ru = ruta; lugarNuevo = nuevo; pideElige = el; if (nuevo) { pideVarios.clear(); fi.clear(); plegados.clear(); sale.clear(); tx.clear(); }
    if (!ojo.directories().isEmpty()) ojo.removePaths(ojo.directories()); if (modo == "carpeta") ojo.addPath(ruta); recarga();
}
void Vista::recarga() {
    if (mo == "busca" ) { if (tx.isEmpty()) { pon({}, {}, lugarNuevo, false); return; } if (!lugarNuevo) { busca(tx); return; } }
    if (para) *para = true; auto p = para = std::make_shared<std::atomic<bool>>(false); const quint64 g = ++gen; const QString m = mo, r = ru; carga = true; Q_EMIT cambiaCarga(); QPointer<Vista> yo(this); const bool rapido = lugarNuevo; const QStringList favs = m == "fav" ? Motor::uno()->favoritos() : QStringList(), vols = m == "papelera" ? Motor::uno()->volumenes() : QStringList();
    if (lugarNuevo) QTimer::singleShot(150, this, [=, this] { if (gen != g || !lugarNuevo) return; const QString el = pideElige; pon({}, {}, true, false); pideElige = el; lugarNuevo = true; carga = true; Q_EMIT cambiaCarga(); }); // si tarda, la pagina nueva entra ya y se llena despues
    pozo()->start([=] {
        Lista l; QString e; Motor *mt = Motor::uno();
        if (m == "carpeta") l = leeCarpeta(r, &e);
        else if (m == "fav") { for (const QString &x : favs) { const QFileInfo i(x); if (!i.exists()) continue; Entrada n; n.ruta = x; n.nombre = i.fileName(); n.dir = i.isDir(); n.tam = n.dir ? 0 : i.size(); n.fecha = i.lastModified().toSecsSinceEpoch(); n.tipo = tipoDe(n.nombre, n.dir ? 0040000 : 0); l << n; } }
        else if (m == "papelera") { for (const auto &x : ops::listaPapelera(vols)) { const QFileInfo i(x.archivo); Entrada n; n.ruta = x.archivo; n.nombre = x.original.isEmpty() ? i.fileName() : QFileInfo(x.original).fileName(); n.dir = i.isDir() && !i.isSymLink(); n.enlace = i.isSymLink(); n.tam = n.dir ? 0 : i.size(); n.fecha = x.fecha ? x.fecha : i.lastModified().toSecsSinceEpoch(); n.extra = x.original; n.info = x.info; n.tipo = tipoDe(n.nombre, n.dir ? 0040000 : 0); l << n; } }
        else if (m != "busca") {
            auto quiere = [&](const Entrada &x) { if (m == "recientes") return true; if (m == "doc") return x.tipo == Pdf || x.tipo == Doc || x.tipo == Hoja || x.tipo == Presenta || x.tipo == Texto; if (m == "img") return x.tipo == Imagen; if (m == "vid") return x.tipo == Video; if (m == "mus") return x.tipo == Audio; if (m == "zip") return x.tipo == Comprimido;
                if (m == "cap") { if (x.tipo != Imagen && x.tipo != Video) return false; const QString n = llano(x.nombre), c = llano(x.extra); return n.startsWith("captura") || n.startsWith("screenshot") || n.startsWith("pantalla ") || n.startsWith("grabacion") || n.startsWith("screen") || c == "capturas" || c == "screenshots"; } return false; };
            const auto ix = mt->indice(!rapido, p.get()); for (const Entrada &x : *ix) if (quiere(x)) l << x; if (m == "recientes" && l.size() > 300) { std::nth_element(l.begin(), l.begin() + 300, l.end(), [](const Entrada &a, const Entrada &b) { return a.fecha > b.fecha; }); l.resize(300); } }
        if (*p) return; QMetaObject::invokeMethod(qApp, [=] { if (yo && yo->gen == g) yo->pon(l, e, yo->lugarNuevo, !yo->lugarNuevo); }, Qt::QueuedConnection); });
}
void Vista::busca(const QString &t) {
    if (mo != "busca") return; // el buscador avisa con retraso: si ya se esta en una carpeta, la dejaba vacia
    tx = t.trimmed(); if (para) *para = true; auto p = para = std::make_shared<std::atomic<bool>>(false); const quint64 g = ++gen; if (tx.isEmpty()) { carga = false; Q_EMIT cambiaCarga(); pon({}, {}, false, false); return; }
    carga = true; Q_EMIT cambiaCarga(); const QString r = ru.isEmpty() ? Motor::uno()->casa : ru, q = tx; const bool oc = Motor::uno()->ocultos(); QPointer<Vista> yo(this);
    pozo()->start([=] { buscaEn(r, q, oc, p.get(), [=](const Lista &l) { QMetaObject::invokeMethod(qApp, [=] { if (yo && yo->gen == g) yo->pon(l, {}, false, false); }, Qt::QueuedConnection); }); QMetaObject::invokeMethod(qApp, [=] { if (yo && yo->gen == g) { yo->carga = false; Q_EMIT yo->cambiaCarga(); } }, Qt::QueuedConnection); });
}
void Vista::ordena(Lista &l) const {
    Motor *m = Motor::uno(); const bool cat = agrupa(), b = m->baja() ; const QString o = m->orden(); QCollator c(loc()); c.setNumericMode(true); c.setCaseSensitivity(Qt::CaseInsensitive);
    if (cat) { std::stable_sort(l.begin(), l.end(), [](const Entrada &a, const Entrada &b) { return a.fecha > b.fecha; }); return; }
    if (mo == "busca") { const QString q = llano(tx); QVector<QPair<int, int>> k(l.size()); for (int i = 0; i < l.size(); i++) k[i] = {(llano(l[i].nombre).startsWith(q) ? 0 : 1) * 2 + (l[i].dir ? 0 : 1), i}; std::stable_sort(k.begin(), k.end()); Lista r; r.reserve(l.size()); for (auto &x : k) r << l[x.second]; l = r; return; }
    // clave de orden calculada una vez: con miles de archivos se nota
    std::vector<std::pair<QCollatorSortKey, int>> k; k.reserve(l.size()); for (int i = 0; i < l.size(); i++) k.emplace_back(c.sortKey(l[i].nombre), i);
    std::sort(k.begin(), k.end(), [&](const auto &x, const auto &y) { const Entrada &a = l[x.second], &z = l[y.second]; if (a.dir != z.dir) return a.dir; int r = 0; if (o == "fecha") r = a.fecha < z.fecha ? 1 : a.fecha > z.fecha ? -1 : 0; else if (o == "tam") r = a.tam < z.tam ? 1 : a.tam > z.tam ? -1 : 0; else if (o == "tipo") r = a.tipo != z.tipo ? a.tipo - z.tipo : extDe(a.nombre).compare(extDe(z.nombre)); if (!r) r = x.first.compare(y.first); else if (b) return r > 0; return b && (o == "nombre") ? r > 0 : r < 0; });
    Lista r; r.reserve(l.size()); for (auto &x : k) r << l[x.second]; l = r;
}
void Vista::filtra() {
    QSet<QString> sel; for (int i = 0; i < d.size(); i++) if (i < s.size() && s[i]) sel << d[i].ruta; const bool oc = Motor::uno()->ocultos(); d.clear();
    for (const Entrada &e : std::as_const(todoD)) { if (e.oculto && !oc && mo == "carpeta") continue; if (!fi.isEmpty()) { const bool ok = fi == "DOC" ? e.tipo == Doc : fi == "XLS" ? e.tipo == Hoja : fi == "PDF" ? e.tipo == Pdf : fi == "PPT" ? e.tipo == Presenta : e.tipo == Texto; if (!ok) continue; } d << e; }
    ordena(d); s.fill(false, d.size()); if (!sel.isEmpty()) for (int i = 0; i < d.size(); i++) if (sel.contains(d[i].ruta)) s[i] = true; if (cu >= d.size()) cu = int(d.size()) - 1; if (an >= d.size()) an = cu; agrupaTodo(); sumaSel(); Q_EMIT cambiaTotal();
}
void Vista::pon(Lista l, const QString &e, bool nuevo, bool conAnim) {
    const auto antes = conAnim ? visibles() : QHash<QString, QPointF>(); const QString c = !pideElige.isEmpty() ? pideElige : !nuevo && cu >= 0 && cu < d.size() ? d[cu].ruta : QString(); const int viejo = cu;
    if (!nuevo) { QHash<QString, int> n; for (const Entrada &x : std::as_const(todoD)) if (x.dir && x.hijos != -1) n[x.ruta] = x.hijos; if (!n.isEmpty()) for (Entrada &x : l) if (x.dir) x.hijos = n.value(x.ruta, -1); }
    todoD = std::move(l); er = e; if (mo != "busca") carga = false; sale.clear(); if (nuevo) { d.clear(); s.clear(); cu = an = -1; yy = 0; } filtra(); bool halla = false;
    if (!c.isEmpty()) for (int i = 0; i < d.size(); i++) if (d[i].ruta == c) { cu = an = i; halla = true; break; }
    if (!halla && !nuevo && viejo >= 0) cu = an = qMin(viejo, int(d.size()) - 1); if (halla && !pideElige.isEmpty()) { s.fill(false); s[cu] = true; } pideElige.clear(); lugarNuevo = false;
    if (!pideVarios.isEmpty()) { int p = -1; for (int i = 0; i < d.size(); i++) if (pideVarios.contains(d[i].ruta)) { if (p < 0) { p = i; s.fill(false); } s[i] = true; } if (p >= 0) { cu = an = p; pideVarios.clear(); } }
    sumaSel(); mide(); if (nuevo) Q_EMIT cambiaLugar(); Q_EMIT cambiaCarga(); Q_EMIT cambiaCursor(); Q_EMIT cambiaFiltro(); Q_EMIT cargado(nuevo); if (conAnim) anima(antes); cuentaHijos();
}
void Vista::cuentaHijos() {
    QStringList r; for (const Entrada &e : std::as_const(d)) if (e.dir) r << e.ruta; if (r.isEmpty()) return; const quint64 g = gen; const bool oc = Motor::uno()->ocultos(); QPointer<Vista> yo(this); auto p = para; if (!p) return;
    pozo()->start([=] { QHash<QString, int> n; for (const QString &x : r) { if (*p) return; n[x] = cuenta(x, oc); } QMetaObject::invokeMethod(qApp, [=] { if (!yo || yo->gen != g) return; for (Entrada &e : yo->todoD) if (e.dir) e.hijos = n.value(e.ruta, e.hijos); for (Entrada &e : yo->d) if (e.dir) e.hijos = n.value(e.ruta, e.hijos); if (!yo->cas.isEmpty()) Q_EMIT yo->dataChanged(yo->index(0), yo->index(int(yo->cas.size()) - 1), {Sub, Sub2}); }, Qt::QueuedConnection); });
}
void Vista::elige(const QString &r) { for (int i = 0; i < d.size(); i++) if (d[i].ruta == r) { pulsa(i, 0); return; } pideElige = r; }
// lo que acaba de llegar queda elegido; si aun no esta en la lista, en cuanto se relea la carpeta. Devuelve si ya se ve
bool Vista::eligeVarios(const QStringList &r) {
    pideVarios = QSet<QString>(r.begin(), r.end()); int p = -1, n = 0; for (int i = 0; i < d.size(); i++) if (pideVarios.contains(d[i].ruta)) { n++; if (p < 0) p = i; } if (n < pideVarios.size()) return false;
    s.fill(false); for (int i = 0; i < d.size(); i++) if (pideVarios.contains(d[i].ruta)) s[i] = true; pideVarios.clear(); an = p; ponCursor(p); sumaSel(); return true;
}
void Vista::ponFiltro(const QString &v) { if (fi == v) return; const auto a = visibles(); fi = v; filtra(); cu = an = -1; mide(); Q_EMIT cambiaFiltro(); Q_EMIT cambiaCursor(); anima(a); }
// ---- grupos y colocacion
void Vista::agrupaTodo() {
    gr.clear(); if (!agrupa()) { gr.append({"", "", 0, int(d.size())}); return; } const QDate hoy = QDate::currentDate();
    for (int i = 0; i < d.size(); i++) {
        const QDate q = QDateTime::fromSecsSinceEpoch(d[i].fecha).date(); const qint64 n = q.daysTo(hoy); QString c = q.toString(Qt::ISODate), t;
        if (gr.isEmpty() || gr.last().clave != c) { if (n <= 0) t = "Hoy"; else if (n == 1) t = "Ayer"; else if (n < 7) t = QString("Hace %1 días").arg(n); else t = loc().toString(q, q.year() == hoy.year() ? "d 'de' MMMM" : "d 'de' MMMM 'de' yyyy"); if (n < 0) c = hoy.toString(Qt::ISODate); if (gr.isEmpty() || gr.last().clave != c) { G g; g.clave = c; g.titulo = t; g.ini = i; g.plegado = plegados.contains(c); gr << g; } }
        gr.last().n++; }
}
void Vista::celdas() {
    const qreal z = Motor::uno()->zoom(); if (es == 0) { cols = 1; mx = 24; cw = qMax(100.0, w - 2 * mx); ch = 62; ic = 36; }
    else if (es == 1) { mx = 28; ic = int(std::round(54 * z)); const qreal m = qMax(104.0, ic + 74.0), u = qMax(100.0, w - 2 * mx); cols = qMax(1, int(u / m)); cw = std::floor(u / cols); ch = ic + 104; }
    else { mx = 32; const qreal u = qMax(100.0, w - 2 * mx); cols = qMax(2, int(std::round(u / (138 * z)))); cw = std::floor(u / cols); ch = cw; ic = int(cw) - 4; }
}
void Vista::mide() {
    if (w <= 0) return; celdas(); const bool c = agrupa(); qreal y = c ? 4 : 8; int o = 0;
    for (G &g : gr) { g.y = y; g.ordIni = o; const int f = g.plegado ? 0 : (g.n + cols - 1) / cols; if (!g.plegado) o += g.n; g.alto = (c ? 46 : 0) + f * ch + (c ? (g.plegado ? 4 : 18) : 0); y += g.alto; } total_ = y + 72; // hueco para la barra de seleccion
    const qreal tope = qMax(0.0, total_ - h); if (yy > tope) yy = tope; int n = (int(std::ceil((h + 2 * ch) / ch)) + 1) * cols; if (n > cas.size()) { beginInsertRows({}, int(cas.size()), n - 1); cas.resize(n, -1); des.resize(n); nue.resize(n); endInsertRows(); }
    coloca(true); Q_EMIT cambiaMedida(); Q_EMIT cambiaY(); Q_EMIT cambiaCursor();
}
int Vista::grupoDe(int i) const { int a = 0, b = int(gr.size()) - 1; while (a < b) { const int m = (a + b + 1) / 2; if (gr[m].ini <= i) a = m; else b = m - 1; } return a; }
int Vista::ordDe(int i) const { const G &g = gr[grupoDe(i)]; return g.ordIni + i - g.ini; }
QRectF Vista::rect(int i) const { if (i < 0 || i >= d.size() || gr.isEmpty()) return {}; const G &g = gr[grupoDe(i)]; const int k = i - g.ini; return {mx + (k % cols) * cw, g.y + (agrupa() ? 46 : 0) + (g.plegado ? 0 : (k / cols) * ch), cw, ch}; }
QRectF Vista::marco() const { return cu >= 0 && cu < d.size() && !gr[grupoDe(cu)].plegado ? rect(cu) : QRectF(); }
void Vista::coloca(bool todo) {
    if (cas.isEmpty()) return; QVector<int> n(cas.size(), -1); QVector<Cabezas::C> cc; const qreal a = yy - ch * .6, b = yy + h + ch * .6; const bool cg = agrupa(); primero = 0; bool pr = true;
    for (int gi = 0; gi < gr.size(); gi++) {
        const G &g = gr[gi]; if (g.y + g.alto < a) continue; if (g.y > b) break; if (cg && cc.size() < 9) cc.append({gi, g.titulo, g.n, g.y, g.plegado}); if (g.plegado) continue; const qreal y0 = g.y + (cg ? 46 : 0);
        const int f0 = qMax(0, int(std::floor((a - y0) / ch))), f1 = int(std::floor((b - y0) / ch)); for (int k = f0 * cols; k < qMin(g.n, (f1 + 1) * cols); k++) { const int o = g.ordIni + k; if (pr) { primero = o; pr = false; } n[o % n.size()] = g.ini + k; } }
    if (cg) cab.pon(cc); else cab.pon({}); if (todo) { cas = n; Q_EMIT dataChanged(index(0), index(int(cas.size()) - 1)); return; }
    for (int k = 0; k < n.size(); k++) if (n[k] != cas[k]) { cas[k] = n[k]; des[k] = {}; nue[k] = false; if (n[k] >= 0) Q_EMIT dataChanged(index(k), index(k)); else Q_EMIT dataChanged(index(k), index(k), {Idx}); }
}
void Vista::ponAncho(qreal v) { if (v == w || v <= 0) return; const auto a = visibles(); const int c = cols; w = v; mide(); if (c != cols && c > 0 && !a.isEmpty() && es) anima(a); }
void Vista::ponAlto(qreal v) { if (v == h) return; h = v; mide(); }
void Vista::ponY(qreal v) { if (v == yy) return; yy = v; coloca(false); Q_EMIT cambiaY(); }
void Vista::ponEstilo(int v) { if (v == es) return; const auto a = visibles(); const bool c = cu >= 0 && marco().intersects(QRectF(0, yy, w, h)); const qreal dy = c ? rect(cu).y() - yy : 0; es = v; mide(); if (c) { yy = qBound(0.0, rect(cu).y() - dy, qMax(0.0, total_ - h)); coloca(true); Q_EMIT cambiaY(); } if (!lugarNuevo) anima(a); }
QHash<QString, QPointF> Vista::visibles() const { QHash<QString, QPointF> r; for (int k = 0; k < cas.size(); k++) if (cas[k] >= 0 && cas[k] < d.size()) { const QRectF q = rect(cas[k]); r[d[cas[k]].ruta] = QPointF(q.x() + des[k].x() * ff, q.y() - yy + des[k].y() * ff); } return r; }
void Vista::anima(const QHash<QString, QPointF> &antes) { if (cas.isEmpty()) return; // cada elemento se desliza desde donde estaba; los nuevos aparecen
    for (int k = 0; k < cas.size(); k++) { des[k] = {}; nue[k] = false; if (cas[k] < 0) continue; const QRectF q = rect(cas[k]); const auto i = antes.constFind(d[cas[k]].ruta); if (i == antes.constEnd()) nue[k] = true; else { des[k] = *i - QPointF(q.x(), q.y() - yy); des[k].setY(qBound(-h, des[k].y(), h)); } }
    Q_EMIT dataChanged(index(0), index(int(cas.size()) - 1), {Dx, Dy, Nuevo}); Q_EMIT acomoda();
}
void Vista::pliega(int g) { if (g < 0 || g >= gr.size()) return; const auto a = visibles(); gr[g].plegado = !gr[g].plegado; if (gr[g].plegado) plegados << gr[g].clave; else plegados.remove(gr[g].clave); mide(); anima(a); }
// ---- seleccion y teclado
void Vista::sumaSel() { ns = 0; ts = 0; for (int i = 0; i < s.size(); i++) if (s[i]) { ns++; ts += d[i].tam; } Q_EMIT cambiaSel(); if (!cas.isEmpty()) Q_EMIT dataChanged(index(0), index(int(cas.size()) - 1), {Sel}); }
QString Vista::resumen() const { return QString("%1 seleccionado%2").arg(ns).arg(ns == 1 ? "" : "s") + (ts ? "  ·  " + tamTexto(ts) : ""); }
void Vista::ponCursor(int i) { cu = i; Q_EMIT cambiaCursor(); }
void Vista::rango(int a, int b, bool limpia) { if (limpia) s.fill(false); for (int i = qMax(0, qMin(a, b)); i <= qMax(a, b) && i < s.size(); i++) if (!gr[grupoDe(i)].plegado) s[i] = true; }
void Vista::pulsa(int i, int m) {
    if (i < 0 || i >= d.size()) { if (!(m & (Qt::ControlModifier | Qt::ShiftModifier))) todo(false); return; }
    if ((m & Qt::ShiftModifier) && an >= 0) rango(an, i, !(m & Qt::ControlModifier)); else if (m & Qt::ControlModifier) { s[i] = !s[i]; an = i; } else { s.fill(false); s[i] = true; an = i; } ponCursor(i); sumaSel();
}
int Vista::mueve(int dx, int dy, int m) {
    if (d.isEmpty()) return -1; int n = cu; if (n < 0 || gr[grupoDe(n)].plegado) { n = -1; for (int k = 0; k < cas.size(); k++) if (cas[k] >= 0 && rect(cas[k]).y() >= yy - 2 && (n < 0 || cas[k] < n)) n = cas[k]; if (n < 0) return -1; }
    else if (dx) { n += dx; while (n >= 0 && n < d.size() && gr[grupoDe(n)].plegado) n += dx; if (n < 0 || n >= d.size()) n = cu; }
    else for (int v = 0; v < std::abs(dy); v++) { int gi = grupoDe(n); const G &g = gr[gi]; const int k = n - g.ini, c = k % cols, f = k / cols; int r = n;
            if (dy > 0) { if ((f + 1) * cols < g.n) r = g.ini + qMin(g.n - 1, (f + 1) * cols + c); else { int j = gi + 1; while (j < gr.size() && gr[j].plegado) j++; if (j < gr.size()) r = gr[j].ini + qMin(gr[j].n - 1, c); } }
            else { if (f > 0) r = g.ini + (f - 1) * cols + c; else { int j = gi - 1; while (j >= 0 && gr[j].plegado) j--; if (j >= 0) { const int uf = (gr[j].n - 1) / cols; r = gr[j].ini + qMin(gr[j].n - 1, uf * cols + c); } } } if (r == n) break; n = r; }
    if (m & Qt::ControlModifier && !(m & Qt::ShiftModifier)) { ponCursor(n); sumaSel(); } else pulsa(n, m & Qt::ShiftModifier); return n;
}
int Vista::salta(const QString &q, int m) { if (d.isEmpty()) return -1; if (q == "pag+" || q == "pag-") return mueve(0, (q == "pag+" ? 1 : -1) * qMax(1, int(h / ch) - 1), m); const int n = q == "ini" ? 0 : int(d.size()) - 1; if (m & Qt::ControlModifier && !(m & Qt::ShiftModifier)) { ponCursor(n); sumaSel(); } else pulsa(n, m & Qt::ShiftModifier); return n; }
int Vista::letra(const QString &l) {
    if (l.isEmpty()) { pre.clear(); return -1; }
    if (!tl.isValid() || tl.elapsed() > 900) pre.clear(); tl.start(); const QString x = llano(l); const bool rep = pre.size() == 1 && pre == x; if (!rep) pre += x; const int n = int(d.size()), ini = pre.size() == 1 ? cu + 1 : qMax(0, cu);
    for (int k = 0; k < n; k++) { const int i = (ini + k) % n; if (llano(d[i].nombre).startsWith(pre) && !gr[grupoDe(i)].plegado) { pulsa(i, 0); return i; } } return -1;
}
int Vista::en(qreal x, qreal y) const { for (int k = 0; k < cas.size(); k++) if (cas[k] >= 0 && cas[k] < d.size()) { const QRectF q = rect(cas[k]); if ((es == 0 ? q.adjusted(0, 1, 0, -1) : es == 1 ? q.adjusted(5, 3, -5, -3) : q).contains(x, y)) return cas[k]; } return -1; }
void Vista::iniciaBanda() { base = s; }
void Vista::marcaBanda(qreal x, qreal y, qreal x2, qreal y2, bool sumar) { const QRectF b = QRectF(QPointF(x, y), QPointF(x2, y2)).normalized(); bool c = false; for (int i = 0; i < d.size(); i++) { const G &g = gr[grupoDe(i)]; const bool v = (sumar && i < base.size() && base[i]) || (!g.plegado && rect(i).adjusted(8, 6, -8, -6).intersects(b)); if (v != s[i]) { s[i] = v; c = true; if (v) cu = an = i; } } if (c) { sumaSel(); Q_EMIT cambiaCursor(); } }
void Vista::todo(bool si) { s.fill(si); if (si) for (const G &g : std::as_const(gr)) if (g.plegado) for (int i = g.ini; i < g.ini + g.n; i++) s[i] = false; sumaSel(); }
void Vista::invierte() { for (int i = 0; i < s.size(); i++) s[i] = !s[i] && !gr[grupoDe(i)].plegado; sumaSel(); }
QStringList Vista::rutas() const { QStringList r; for (int i = 0; i < d.size(); i++) if (s[i]) r << d[i].ruta; return r; }
QVariantList Vista::items() const { QVariantList r; for (int i = 0; i < d.size(); i++) if (s[i]) r << dato(i); return r; }
QVariantMap Vista::dato(int i) const { if (i < 0 || i >= d.size()) return {}; const Entrada &e = d[i]; return {{"ruta", e.ruta}, {"nombre", e.nombre}, {"dir", e.dir}, {"tipo", int(e.tipo)}, {"tipoTexto", nombreTipo(e)}, {"icono", iconoDe(e)}, {"mini", conMini(e) ? idMini(e) : QString()}, {"tam", e.dir ? hijosTexto(e.hijos) : tamTexto(e.tam)}, {"fecha", loc().toString(QDateTime::fromSecsSinceEpoch(e.fecha), "d 'de' MMMM 'de' yyyy, HH:mm")}, {"original", mo == "papelera" ? e.extra : QString()}, {"info", e.info}, {"idx", i}}; }
void Vista::marcaSale() { for (int i = 0; i < d.size(); i++) if (s[i]) sale << d[i].ruta; if (!cas.isEmpty()) Q_EMIT dataChanged(index(0), index(int(cas.size()) - 1), {Sale}); QTimer::singleShot(4000, this, [this] { if (sale.isEmpty()) return; sale.clear(); if (!cas.isEmpty()) Q_EMIT dataChanged(index(0), index(int(cas.size()) - 1), {Sale}); }); }
