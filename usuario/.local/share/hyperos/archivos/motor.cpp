#include "motor.h"
#include "porta.h"
#include "gio.h"
#include "imagenes.h"
#include <QClipboard>
#include <QCollator>
#include <QDateTime>
#include <QDir>
#include <QDrag>
#include <QFileInfo>
#include <QGuiApplication>
#include <QMimeData>
#include <QPainter>
#include <QProcess>
#include <QQuickItem>
#include <QQuickWindow>
#include <QStandardPaths>
#include <QStorageInfo>
#include <QThread>
#include <QThreadPool>
#include <QTimer>
#include <fcntl.h>
#include <pwd.h>
#include <sys/stat.h>
using namespace ops;
static QString xdg(QStandardPaths::StandardLocation l) { return QStandardPaths::writableLocation(l); }
static QString plural(qsizetype n, const char *u = "elemento") { return QString("%1 %2%3").arg(n).arg(u, n == 1 ? "" : "s"); }
static QString cita(const QStringList &r) { return r.size() == 1 ? "«" + QFileInfo(r[0]).fileName() + "»" : plural(r.size()); }
static qint64 ahora() { return QDateTime::currentMSecsSinceEpoch(); }
void Tarea::cancela() { t->cancelar = true; parando = true; detalle = "Cancelando…"; Q_EMIT cambia(); }
Motor *Motor::uno() { static Motor *m = new Motor; return m; }
Motor::Motor(QObject *p) : QObject(p), casa(QDir::homePath()), aj(QSettings::IniFormat, QSettings::UserScope, "hyperos", "archivos") {
    oc = aj.value("ocultos", false).toBool(); bj = aj.value("baja", false).toBool(); ord = aj.value("orden", "nombre").toString(); zm = qBound(.7, aj.value("zoom", 1.0).toDouble(), 2.2);
    // el portapapeles se lee en otro hilo. Con los avisos de QClipboard callados, los campos de texto tampoco se paran a preguntar por el
    QGuiApplication::clipboard()->blockSignals(true); porta = new Porta(this); connect(porta, &Porta::leido, this, [this](const QStringList &r, bool c, bool im, bool bien) { if (bien || !QGuiApplication::clipboard()->ownsClipboard()) ponCopiado(r, c, im); }); connect(porta, &Porta::imagen, this, &Motor::guardaImagen); porta->start(QThread::LowPriority);
    QTimer::singleShot(0, this, [this] { gio::alCambiar([this] { Q_EMIT cambiaLugares(); }); });
}
QVariant Motor::ajuste(const QString &k, const QVariant &d) const { QVariant v = aj.value(k, d); if (d.typeId() == QMetaType::Bool) return v.toBool(); if (d.canConvert<double>() && d.typeId() != QMetaType::QString) return v.toDouble(); return v; }
void Motor::guarda(const QString &k, const QVariant &v) { aj.setValue(k, v); }
void Motor::ponOcultos(bool v) { if (oc == v) return; oc = v; aj.setValue("ocultos", v); Q_EMIT cambiaAjustes(); }
void Motor::ponOrden(const QString &v) { if (ord == v) return; ord = v; aj.setValue("orden", v); Q_EMIT cambiaAjustes(); }
void Motor::ponBaja(bool v) { if (bj == v) return; bj = v; aj.setValue("baja", v); Q_EMIT cambiaAjustes(); }
void Motor::ponZoom(qreal v) { v = qBound(.7, v, 2.2); if (qFuzzyCompare(zm, v)) return; zm = v; aj.setValue("zoom", v); Q_EMIT cambiaAjustes(); }

// ---- barra lateral: solo lugares y tipos de archivo
QVariantList Motor::lugares() const {
    QVariantList l; auto p = [&](const char *modo, const QString &ruta, const char *n, const char *color, const char *glifo) { l << QVariantMap{{"modo", modo}, {"ruta", ruta}, {"nombre", n}, {"color", color}, {"glifo", glifo}}; };
    p("recientes", "", "Recientes", "", "schedule"); p("busca", "", "Buscar", "", "search");
    p("carpeta", casa, "Carpeta personal", "#ffc107", "folder"); p("doc", "", "Documentos", "#ffc107", "article"); p("img", "", "Imágenes", "#7561ff", "image"); p("vid", "", "Vídeos", "#7561ff", "videocam"); p("mus", "", "Música", "#fa382e", "music_note"); p("zip", "", "Comprimidos", "#2f7fff", "zip");
    p("carpeta", xdg(QStandardPaths::DownloadLocation), "Descargas", "#1fcb3a", "arrow_downward"); p("fav", "", "Favoritos", "#fa382e", "favorite"); p("cap", "", "Capturas", "#7565ee", "screenshot_region"); p("papelera", "", "Papelera", "#8b9caf", "delete"); return l;
}
QVariantList Motor::discos() const { QVariantList l; for (const auto &v : gio::volumenes()) l << QVariantMap{{"id", v.id}, {"nombre", v.nombre}, {"ruta", v.ruta}, {"montado", v.montado}, {"expulsable", v.expulsable}, {"glifo", v.usb ? "usb" : "hard_drive"}}; l << QVariantMap{{"id", "/"}, {"nombre", "Sistema"}, {"ruta", "/"}, {"montado", true}, {"expulsable", false}, {"glifo", "hard_drive"}}; return l; }
QStringList Motor::volumenes() const { QStringList r; for (const auto &v : gio::volumenes()) if (v.montado) r << v.ruta; return r; }
void Motor::montar(const QString &id) { gio::monta(id, [this](const QString &e, const QString &r) { if (e.isEmpty()) { if (!r.isEmpty()) Q_EMIT montado(r); } else Q_EMIT aviso("No se pudo abrir el disco: " + e, "error", false); Q_EMIT cambiaLugares(); }); }
void Motor::expulsar(const QString &id, const QString &n) { Q_EMIT aviso("Expulsando " + n + "…", "eject", false); gio::expulsa(id, [this, n](const QString &e) { Q_EMIT aviso(e.isEmpty() ? "Ya puedes retirar " + n : "No se pudo expulsar: " + e, e.isEmpty() ? "eject" : "error", false); Q_EMIT cambiaLugares(); }); }
QStringList Motor::favoritos() const { return aj.value("favoritos").toStringList(); }
bool Motor::esFavorito(const QString &r) const { return favoritos().contains(r); }
void Motor::favorito(const QString &r) { QStringList f = favoritos(); const bool q = f.removeAll(r); if (!q) f << r; aj.setValue("favoritos", f); Q_EMIT aviso(q ? "Quitado de Favoritos" : "Añadido a Favoritos", "favorite", false); Q_EMIT archivosCambiados(); }
std::shared_ptr<const Lista> Motor::indice(bool nuevo, std::atomic<bool> *para) { { QMutexLocker l(&mi); if (ind && !nuevo && ahora() - cuandoInd < 20000) return ind; } auto n = std::make_shared<const Lista>(indexa(casa, para)); QMutexLocker l(&mi); if (!*para) { ind = n; cuandoInd = ahora(); } return n; }

// ---- operaciones: cada una en su hilo; la interfaz solo recibe avisos
QList<QObject *> Motor::tareas() const { QList<QObject *> l; for (Tarea *t : ts) if (t->desde && ahora() - t->desde > 300) l << t; return l; }
void Motor::lanza(const QString &titulo, std::function<void(Trabajo &)> f, std::function<void(Trabajo &)> fin) {
    auto *q = new Tarea(this); q->titulo = titulo; q->t = std::make_shared<Trabajo>(); q->desde = ahora(); ts << q; auto t = q->t;
    QTimer::singleShot(350, q, [this] { Q_EMIT cambiaTareas(); });
    t->avance = [this, q, t](qint64 h, qint64 n, const QString &a) { QMetaObject::invokeMethod(q, [q, h, n, a] { if (q->parando) return; q->progreso = n > 0 ? qMin(1.0, double(h) / n) : -1; q->detalle = a; Q_EMIT q->cambia(); }, Qt::QueuedConnection); };
    t->pregunta = [this, t](const Conflicto &c, bool *todos) { // se pregunta de uno en uno
        QMutexLocker l(&turno); if (t->cancelar) return Cancelar; while (espera.tryAcquire()) {} hayPregunta = true; preguntando = t.get();
        auto f = [](qint64 s) { return QDateTime::fromSecsSinceEpoch(s).toString("dd/MM/yyyy HH:mm"); };
        const QVariantMap m{{"nombre", QFileInfo(c.destino).fileName()}, {"origen", c.origen}, {"destino", c.destino}, {"carpeta", QFileInfo(c.destino).dir().dirName()}, {"dirs", c.origenDir && c.destinoDir}, {"puede", c.puede}, {"nuevo", (c.origenDir ? "Carpeta" : tamTexto(c.tamO)) + " · " + f(c.fO)}, {"viejo", (c.destinoDir ? "Carpeta" : tamTexto(c.tamD)) + " · " + f(c.fD)}, {"masNuevo", c.fO > c.fD}};
        QMetaObject::invokeMethod(this, [this, m] { bool hay = false; for (QWindow *w : QGuiApplication::topLevelWindows()) hay = hay || w->isVisible(); if (hay) Q_EMIT conflicto(m); else responde(Omitir, true); }, Qt::QueuedConnection); // sin ventana nadie puede decidir: no se toca
        while (!espera.tryAcquire(1, 200)) if (t->cancelar) { hayPregunta = false; QMetaObject::invokeMethod(this, [this] { Q_EMIT sinConflicto(); }, Qt::QueuedConnection); return Cancelar; }
        hayPregunta = false; *todos = respTodos; return resp; };
    QThread *h = QThread::create([f, t] { f(*t); }); h->setParent(this);
    connect(h, &QThread::finished, this, [this, q, t, fin, h] { h->deleteLater(); ts.removeOne(q); q->estado = t->cancelar || !t->errores.isEmpty() ? 2 : 1; Q_EMIT q->cambia(); QTimer::singleShot(4000, q, &QObject::deleteLater); /* la tarjeta aun se despide */ t->avance = nullptr; t->pregunta = nullptr; Q_EMIT cambiaTareas(); if (fin) fin(*t); { QMutexLocker l(&mi); cuandoInd = 0; } Q_EMIT archivosCambiados(); quizaSal(); });
    h->start(QThread::LowPriority);
}
void Motor::responde(int r, bool todos) { if (!hayPregunta) return; resp = Resp(r); respTodos = todos; espera.release(); Q_EMIT sinConflicto(); }
void Motor::quizaSal() { if (!ts.isEmpty()) return; for (QWindow *w : QGuiApplication::topLevelWindows()) if (w->isVisible()) return; static QTimer *esp = nullptr; // sin ventanas espera 3 minutos: volver a abrir es instantaneo
    if (!esp) { esp = new QTimer(this); esp->setSingleShot(true); esp->setInterval(qEnvironmentVariableIntValue("HYPER_ESPERA") > 0 ? qEnvironmentVariableIntValue("HYPER_ESPERA") : 180000); connect(esp, &QTimer::timeout, this, [this] { if (!ts.isEmpty()) return; for (QWindow *w : QGuiApplication::topLevelWindows()) if (w->isVisible()) return; qApp->quit(); }); } esp->start(); }
// identidad de un archivo: si otro ocupa su nombre, deshacer no debe tocarlo
static QString quien(const QString &r) { struct statx s; if (statx(AT_FDCWD, QFile::encodeName(r).constData(), AT_SYMLINK_NOFOLLOW, STATX_INO | STATX_BTIME, &s)) return {}; return QString("%1:%2:%3:%4.%5").arg(s.stx_dev_major).arg(s.stx_dev_minor).arg(s.stx_ino).arg(s.stx_btime.tv_sec).arg(s.stx_btime.tv_nsec); }
void Motor::olvida() { if (pila.isEmpty()) return; pila.clear(); Q_EMIT cambiaDeshacer(); } // lo ultimo no tiene vuelta: tampoco se deshace algo mas viejo sin querer
void Motor::apunta(int tipo, const QVector<Par> &p, const QString &t) { if (p.isEmpty()) return; QStringList ids; for (const Par &x : p) ids << quien(x.b); pila.append({tipo, p, t, ids}); if (pila.size() > 30) pila.removeFirst(); Q_EMIT cambiaDeshacer(); }
static QString pega(const Trabajo &t) { return t.errores.size() == 1 ? t.errores[0] : QString("%1 problemas. %2").arg(t.errores.size()).arg(t.errores[0]); }
void Motor::trae(const QStringList &r, const QString &destino, bool mover, bool cortado) {
    if (r.isEmpty()) return; const QString d = destino == casa ? QString("Carpeta personal") : QFileInfo(destino).fileName().isEmpty() ? destino : QFileInfo(destino).fileName();
    lanza((mover ? "Moviendo " : "Copiando ") + cita(r) + " a " + d, [=](Trabajo &t) { if (mover) t.mueve(r, destino); else t.copia(r, destino); }, [=, this](Trabajo &t) {
        if (cortado) { // lo que no llego a moverse sigue cortado; si se movio todo, el portapapeles queda libre
            pegando = false; if (pc && pr == r) { QStringList q; for (const QString &x : r) if (QFileInfo(x).isSymLink() || QFileInfo::exists(x)) q << x; if (q.isEmpty()) { QGuiApplication::clipboard()->clear(); ponCopiado({}, false, false); } else if (q != r) ponPortapapeles(q, true); } }
        if (!t.hechos.isEmpty()) { QStringList l; for (const Par &p : t.hechos) l << p.b; Q_EMIT nuevas(l, destino); }
        if (!t.fundido && !t.cancelar) apunta(mover ? 0 : 1, t.hechos, mover ? "Traslado deshecho" : "Copia deshecha"); else olvida();
        if (t.cancelar) Q_EMIT aviso(mover ? "Cancelado. Lo que falta por mover sigue en su sitio" : "Cancelado. Los originales están intactos; lo ya copiado se queda", "block", false);
        else if (!t.errores.isEmpty()) Q_EMIT aviso(pega(t), "error", false);
        else if (!t.hechos.isEmpty()) Q_EMIT aviso((mover ? "Movido a " : "Copiado a ") + d + (t.omitidos ? QString(" (%1 sin cambiar)").arg(t.omitidos) : ""), mover ? "drive_file_move" : "file_copy", !t.fundido); });
}
void Motor::copiar(const QStringList &r, bool cortar) {
    if (r.isEmpty()) return; ponPortapapeles(r, cortar); Q_EMIT aviso(cita(r) + (cortar ? " para mover" : r.size() == 1 ? " copiado" : " copiados"), cortar ? "content_cut" : "content_copy", false);
}
void Motor::ponPortapapeles(const QStringList &r, bool cortar) {
    auto *m = new QMimeData; QList<QUrl> u; QByteArray g = cortar ? "cut" : "copy"; for (const QString &x : r) { u << QUrl::fromLocalFile(x); g += '\n' + u.last().toEncoded(); }
    m->setUrls(u); m->setData("x-special/gnome-copied-files", g); m->setData("application/x-kde-cutselection", cortar ? "1" : "0"); m->setText(r.join('\n')); QGuiApplication::clipboard()->setMimeData(m); ponCopiado(r, cortar, false);
}
void Motor::ponCopiado(const QStringList &r, bool cortar, bool imagen) { cortar = cortar && !r.isEmpty(); if (r == pr && cortar == pc && imagen == pi) return; pr = r; pc = cortar; pi = imagen; cortados = cortar ? QSet<QString>(r.begin(), r.end()) : QSet<QString>(); Q_EMIT cambiaPortapapeles(); }
void Motor::guardaImagen(const QByteArray &d, const QString &ext) { // tal como la entrega el otro programa, sin volver a comprimirla
    const QString destino = dondeImagen; dondeImagen.clear(); if (destino.isEmpty()) return; if (d.isEmpty()) { Q_EMIT aviso("El otro programa no entregó la imagen", "error", false); return; }
    QString f; const QString e = creaArchivo(destino, "Imagen pegada." + ext, &f); QFile a(f); if (!e.isEmpty() || !a.open(QIODevice::WriteOnly) || a.write(d) != d.size() || !a.flush()) { Q_EMIT aviso(e.isEmpty() ? "No se pudo guardar la imagen" : e, "error", false); return; }
    apunta(1, {{f, f, {}}}, "Imagen quitada"); Q_EMIT archivosCambiados(); Q_EMIT nuevas({f}, destino); Q_EMIT aviso("Imagen pegada", "image", true); }
void Motor::pegar(const QString &destino) {
    const QStringList r = pr; const bool c = pc; if (r.isEmpty()) { if (!pi) Q_EMIT aviso("No hay nada que pegar", "content_paste_off", false); else if (dondeImagen.isEmpty()) { dondeImagen = destino; porta->pideImagen(); } return; }
    if (c) { // antes se vaciaba el portapapeles sin saber si se habia movido: pegar en la misma carpeta, o un fallo, perdia lo cortado
        if (pegando) return; bool aqui = true; for (const QString &x : std::as_const(r)) aqui = aqui && QFileInfo(QFileInfo(x).path()).canonicalFilePath() == QFileInfo(destino).canonicalFilePath();
        if (aqui) { Q_EMIT aviso(r.size() == 1 ? "Ya está en esta carpeta" : "Ya están en esta carpeta", "content_paste_off", false); return; } pegando = true; }
    trae(r, destino, c, c);
}
void Motor::suelta(const QList<QUrl> &u, const QString &destino, int mods, bool interno) {
    QStringList r; for (const QUrl &x : u) if (x.isLocalFile()) r << x.toLocalFile(); if (r.isEmpty()) return; struct stat a, b; bool mismo = !lstat(QFile::encodeName(r[0]).constData(), &a) && !stat(QFile::encodeName(destino).constData(), &b) && a.st_dev == b.st_dev;
    trae(r, destino, (mods & Qt::ShiftModifier) || (interno && mismo && !(mods & Qt::ControlModifier))); // de otra aplicacion: copiar, salvo Mayus
}
void Motor::papelera(const QStringList &r) {
    if (r.isEmpty()) return; lanza("Enviando a la papelera", [=](Trabajo &t) { t.papelera(r); }, [=, this](Trabajo &t) { apunta(2, t.hechos, "Restaurado"); if (!t.errores.isEmpty()) Q_EMIT aviso(pega(t), "error", !t.hechos.isEmpty()); else Q_EMIT aviso(cita(r) + " en la papelera", "delete", true); });
}
void Motor::borrar(const QStringList &r) {
    if (r.isEmpty()) return;
    lanza("Eliminando " + cita(r), [=](Trabajo &t) { t.borra(r); }, [=, this](Trabajo &t) {
        const QStringList bases = [&] { QStringList b; for (const Par &p : t.hechos) b << p.a; return b; }(); for (const QString &x : bases) { const int i = x.lastIndexOf("/files/"); if (i > 0 && (x.contains("/Trash/files/") || x.contains("/.Trash-")) && !x.mid(i + 7).contains('/')) QFile::remove(x.left(i) + "/info/" + x.mid(i + 7) + ".trashinfo"); }
        if (!t.hechos.isEmpty()) olvida();
        if (t.cancelar) Q_EMIT aviso("Cancelado a mitad de eliminar", "block", false); else Q_EMIT aviso(t.errores.isEmpty() ? cita(r) + (r.size() == 1 ? " eliminado" : " eliminados") : pega(t), t.errores.isEmpty() ? "delete_forever" : "error", false); });
}
int Motor::enPapelera() const { return listaPapelera(volumenes()).size(); }
void Motor::vaciar() { QStringList r; for (const auto &e : listaPapelera(volumenes())) r << e.archivo; borrar(r); }
void Motor::restaurar(const QVariantList &items) { QVector<Par> p; for (const QVariant &v : items) { const QVariantMap m = v.toMap(); if (m["original"].toString().isEmpty()) continue; p.append({m["ruta"].toString(), m["original"].toString(), m["info"].toString()}); } if (p.isEmpty()) { Q_EMIT aviso("No se sabe de dónde venía", "error", false); return; } lanza("Restaurando", [=](Trabajo &t) { t.restaura(p); }, [=, this](Trabajo &t) { Q_EMIT aviso(t.errores.isEmpty() ? (t.hechos.isEmpty() ? QString("Nada que restaurar") : plural(t.hechos.size()) + " de vuelta en su sitio") : pega(t), t.errores.isEmpty() ? "restore_from_trash" : "error", false); }); }
QString Motor::renombrar(const QString &ruta, const QString &nuevo) { QString f; const QString e = renombra(ruta, nuevo, &f); if (!e.isEmpty()) { Q_EMIT aviso(e, "error", false); return {}; } if (f != ruta) { apunta(0, {{ruta, f, {}}}, "Nombre anterior recuperado"); QStringList fv = favoritos(); const qsizetype i = fv.indexOf(ruta); if (i >= 0) { fv[i] = f; aj.setValue("favoritos", fv); } { QMutexLocker l(&mi); cuandoInd = 0; } Q_EMIT archivosCambiados(); } return f; }
QString Motor::crear(const QString &dir, bool carpeta, const QString &nombre) { QString f; const QString e = carpeta ? creaCarpeta(dir, nombre, &f) : creaArchivo(dir, nombre, &f); if (!e.isEmpty()) { Q_EMIT aviso(e, "error", false); return {}; } apunta(1, {{f, f, {}}}, "Creación deshecha"); Q_EMIT archivosCambiados(); return f; }
void Motor::comprimir(const QStringList &r, const QString &dir, const QString &nombre) { lanza("Comprimiendo " + cita(r), [=](Trabajo &t) { t.comprime(r, dir, nombre); }, [this](Trabajo &t) { if (t.cancelar) return; if (!t.errores.isEmpty()) { Q_EMIT aviso(pega(t), "error", false); return; } apunta(1, t.hechos, "Compresión deshecha"); Q_EMIT nueva(t.hechos.value(0).b); Q_EMIT aviso("Creado «" + QFileInfo(t.hechos.value(0).b).fileName() + "»", "folder_zip", true); }); }
void Motor::extraer(const QString &r, const QString &dir) { lanza("Extrayendo " + cita({r}), [=](Trabajo &t) { t.extrae(r, dir); }, [this](Trabajo &t) { if (t.cancelar) return; if (!t.errores.isEmpty()) { Q_EMIT aviso(pega(t), "error", false); return; } apunta(1, t.hechos, "Extracción deshecha"); Q_EMIT nueva(t.hechos.value(0).b); Q_EMIT aviso("Extraído en «" + QFileInfo(t.hechos.value(0).b).fileName() + "»", "folder_open", true); }); }
void Motor::deshacer() {
    if (pila.isEmpty()) { Q_EMIT aviso("No hay nada que deshacer", "undo", false); return; } const Deshecho d = pila.takeLast(); Q_EMIT cambiaDeshacer(); QVector<Par> p; QStringList r; for (int i = 0; i < d.p.size(); i++) { const Par &x = d.p[i]; const QString q = quien(x.b); if (q.isEmpty() || q != d.ids.value(i)) continue; if (d.tipo == 1) r << x.b; else p.append({x.b, x.a, x.info}); }
    if (r.isEmpty() && p.isEmpty()) { Q_EMIT aviso("Eso ya cambió después: no se ha tocado", "undo", false); return; }
    lanza("Deshaciendo", [=](Trabajo &t) { if (d.tipo == 0) t.mueveA(p); else if (d.tipo == 1) t.papelera(r); else t.restaura(p); }, [=, this](Trabajo &t) { Q_EMIT aviso(t.errores.isEmpty() ? d.texto : pega(t), t.errores.isEmpty() ? "undo" : "error", false); });
}

// ---- abrir y consultar
void Motor::abrir(const QString &r) { const QString e = gio::abre(r); if (e == "sin-app") Q_EMIT sinApp(r); else if (!e.isEmpty()) Q_EMIT aviso("No se pudo abrir: " + e, "error", false); }
QVariantList Motor::apps(const QString &r, bool todas) const { QVariantList l; for (const auto &a : gio::apps(r, todas)) l << QVariantMap{{"id", a.id}, {"nombre", a.nombre}, {"icono", a.icono}, {"defecto", a.defecto}}; return l; }
void Motor::abrirCon(const QString &id, const QStringList &r, bool siempre) { const QString e = gio::abreCon(id, r, siempre); if (!e.isEmpty()) Q_EMIT aviso("No se pudo abrir: " + e, "error", false); }
void Motor::terminal(const QString &dir) { if (!QProcess::startDetached("xfce4-terminal", {"--working-directory=" + dir}, dir)) Q_EMIT aviso("No se pudo abrir la terminal", "error", false); }
void Motor::copiarTexto(const QString &t) { QGuiApplication::clipboard()->setText(t); Q_EMIT aviso("Ruta copiada", "content_copy", false); }
QVariantMap Motor::espacio(const QString &r) const { const QStorageInfo s(r.isEmpty() ? casa : r); return {{"libre", double(s.bytesAvailable())}, {"total", double(s.bytesTotal())}, {"texto", tamTexto(s.bytesAvailable()) + " libres"}, {"detalle", tamTexto(s.bytesAvailable()) + " libres de " + tamTexto(s.bytesTotal())}}; }
bool Motor::esDir(const QString &r) const { return QFileInfo(r).isDir(); }
QString Motor::completa(const QString &t) const { QString r = t.trimmed(); if (r.startsWith("file://")) r = QUrl(r).toLocalFile(); if (r == "~" || r.startsWith("~/")) r = casa + r.mid(1); if (!r.startsWith('/')) r = casa + "/" + r; return QDir::cleanPath(r); }
QString Motor::texto(const QString &r) const { QFile f(r); if (!f.open(QIODevice::ReadOnly)) return {}; const QByteArray b = f.read(60000); if (b.left(4000).contains('\0')) return {}; return QString::fromUtf8(b); }
QVariantMap Motor::propiedades(const QStringList &r) {
    QVariantMap m; if (r.isEmpty()) return m; if (r.size() > 1) { m["titulo"] = plural(r.size()); m["filas"] = QVariantList{QVariantList{"Ubicación", QFileInfo(r[0]).path()}, QVariantList{"Tamaño", "…"}}; return m; }
    const QFileInfo i(r[0]); struct stat s; if (lstat(QFile::encodeName(r[0]).constData(), &s)) return m; Entrada e; e.nombre = i.fileName().isEmpty() ? r[0] : i.fileName(); e.dir = i.isDir(); e.enlace = S_ISLNK(s.st_mode); e.tipo = tipoDe(e.nombre, e.dir ? S_IFDIR : s.st_mode);
    auto f = [](const QDateTime &d) { return d.isValid() ? d.toString("dd/MM/yyyy HH:mm") : QString("—"); }; const char *b = "rwxrwxrwx"; QString p; for (int k = 0; k < 9; k++) p += s.st_mode & (0400 >> k) ? QChar(b[k]) : QChar('-');
    const bool lee = i.isReadable(), esc = i.isWritable(); QVariantList l{QVariantList{"Tipo", nombreTipo(e)}, QVariantList{"Ubicación", i.path()}, QVariantList{"Tamaño", "…"}}; if (e.enlace) l << QVariant(QVariantList{"Apunta a", i.symLinkTarget()});
    l << QVariant(QVariantList{"Modificado", f(i.lastModified())}) << QVariant(QVariantList{"Creado", f(i.birthTime())}) << QVariant(QVariantList{"Abierto", f(i.lastRead())}) << QVariant(QVariantList{"Permisos", QString(lee ? (esc ? "Puedes leer y modificar" : "Solo lectura") : "Sin acceso") + "  ·  " + p}) << QVariant(QVariantList{"Propietario", i.owner()});
    if (e.tipo == Imagen) { const QSize z = tamImagen(r[0]); if (z.isValid()) l.insert(3, QVariantList{"Dimensiones", QString("%1 × %2").arg(z.width()).arg(z.height())}); } m["titulo"] = e.nombre; m["filas"] = l; return m;
}
void Motor::paraMedida() { if (midiendo) *midiendo = true; midiendo.reset(); }
void Motor::mide(const QStringList &r) {
    paraMedida(); auto p = midiendo = std::make_shared<std::atomic<bool>>(false); QThreadPool::globalInstance()->start([=, this] { qint64 t = 0; int n = 0; for (const QString &x : r) t += tamano(x, p.get(), &n); if (*p) return; const QString s = tamTexto(t) + (r.size() > 1 || QFileInfo(r[0]).isDir() ? QString("  ·  %1").arg(plural(n)) : QString()); QMetaObject::invokeMethod(this, [=, this] { if (!*p) Q_EMIT medido(s, true); }, Qt::QueuedConnection); });
}
void Motor::arrastra(QQuickItem *it, const QStringList &r, const QString &icono) {
    if (r.isEmpty() || !it) return; auto *d = new QDrag(it); auto *m = new QMimeData; QList<QUrl> u; for (const QString &x : r) u << QUrl::fromLocalFile(x); m->setUrls(u); d->setMimeData(m);
    QPixmap p(76, 70); p.fill(Qt::transparent); { QPainter q(&p); q.setRenderHint(QPainter::Antialiasing); q.drawImage(QRect(6, 10, 52, 52), pintaIcono(icono, 52)); if (r.size() > 1) { const QString n = QString::number(r.size()); q.setPen(Qt::NoPen); q.setBrush(QColor("#277af7")); const QRect c(p.width() - 34, 2, 30, 22); q.drawRoundedRect(c, 11, 11); q.setPen(Qt::white); QFont f("MiSans Latin"); f.setPixelSize(13); f.setWeight(QFont::DemiBold); q.setFont(f); q.drawText(c, Qt::AlignCenter, n); } }
    d->setPixmap(p); d->setHotSpot(QPoint(20, 20)); d->exec(Qt::CopyAction | Qt::MoveAction, Qt::CopyAction); // quien recibe hace el trabajo: aqui nunca se borra nada
}

QVariantMap Motor::fotos(const QString &r) const {
    const QString dir = QFileInfo(r).path(); QString e; Lista l; for (const Entrada &x : leeCarpeta(dir, &e)) if (!x.dir && x.tipo == Imagen && x.tam > 0 && (!x.oculto || x.ruta == r)) l << x;
    QCollator c{QLocale()}; c.setNumericMode(true); c.setCaseSensitivity(Qt::CaseInsensitive); std::vector<std::pair<QCollatorSortKey, int>> k; k.reserve(l.size()); for (int i = 0; i < l.size(); i++) k.emplace_back(c.sortKey(l[i].nombre), i);
    std::sort(k.begin(), k.end(), [](const auto &a, const auto &b) { return a.first.compare(b.first) < 0; }); QVariantList o; int en = -1; o.reserve(l.size());
    for (const auto &q : k) { const Entrada &x = l[q.second]; if (x.ruta == r) en = int(o.size()); const QString ex = extDe(x.nombre);
        o << QVariantMap{{"ruta", x.ruta}, {"nombre", x.nombre}, {"mini", QString::fromLatin1(QUrl::toPercentEncoding(x.ruta)) + "|" + QString::number(x.fecha) + "|" + QString::number(x.tipo)}, {"tam", tamTexto(x.tam)}, {"fecha", QLocale().toString(QDateTime::fromSecsSinceEpoch(x.fecha), "d 'de' MMMM 'de' yyyy, HH:mm")}, {"viva", ex == "gif"}, {"url", QUrl::fromLocalFile(x.ruta)}}; }
    return {{"lista", o}, {"i", en}, {"carpeta", dir}};
}
QString Motor::medidas(const QString &r) const { const QSize s = tamImagen(r); return s.isValid() ? QString("%1 × %2").arg(s.width()).arg(s.height()) : QString(); }
void Motor::muestra(const QString &r) { Q_EMIT quiereVer({"sel:" + r}); }
