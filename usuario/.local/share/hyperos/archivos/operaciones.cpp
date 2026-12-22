#include "operaciones.h"
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QProcess>
#include <QRandomGenerator>
#include <QSet>
#include <QUrl>
#include <cerrno>
#include <cstdio>
#include <cstring>
#include <dirent.h>
#include <fcntl.h>
#include <linux/fs.h>
#include <sys/ioctl.h>
#include <sys/statvfs.h>
#include <sys/syscall.h>
#include <sys/xattr.h>
#include <unistd.h>

namespace ops {
#ifdef HYPER_PRUEBA
static const int CADA = -1; // en pruebas avisa en cada bloque, para poder cancelar a mitad
#else
static const int CADA = 60;
#endif
static QByteArray cod(const QString &s) { return QFile::encodeName(s); }
static QString dec(const QByteArray &b) { return QFile::decodeName(b); }
static QByteArray padre(const QByteArray &r) { int i = r.lastIndexOf('/'); return i <= 0 ? QByteArray("/") : r.left(i); }
static QByteArray base(const QByteArray &r) { return r.mid(r.lastIndexOf('/') + 1); }
static QByteArray une(const QByteArray &d, const QByteArray &n) { return d.endsWith('/') ? d + n : d + '/' + n; }
static QByteArray limpia(QByteArray r) { while (r.size() > 1 && r.endsWith('/')) r.chop(1); return r; }
static bool existe(const QByteArray &r, struct stat *s = nullptr) { struct stat t; return lstat(r.constData(), s ? s : &t) == 0; }
static QByteArray real(const QByteArray &r) { char *p = realpath(r.constData(), nullptr); QByteArray x = p ? QByteArray(p) : r; free(p); return x; }
static QByteArray temporal(const QByteArray &dir) { return une(dir, ".hyper-" + QByteArray::number(QRandomGenerator::system()->generate64(), 16) + ".parte"); }
static bool nombres(int fd, QVector<QByteArray> &v) { // consume fd
    DIR *d = fdopendir(fd); if (!d) { close(fd); return false; }
    errno = 0; while (dirent *e = readdir(d)) { if (strcmp(e->d_name, ".") && strcmp(e->d_name, "..")) v << QByteArray(e->d_name); errno = 0; }
    const int er = errno; closedir(d); errno = er; return er == 0;
}
static bool nombres(const QByteArray &r, QVector<QByteArray> &v) { int fd = open(r.constData(), O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC); return fd >= 0 && nombres(fd, v); }
static QString traduce(int e) {
    switch (e) {
    case EACCES: case EPERM: return "no tienes permiso"; case ENOSPC: case EDQUOT: return "no queda espacio en el disco"; case ENOENT: return "ya no existe";
    case EROFS: return "el disco es de solo lectura"; case EIO: return "error de lectura o escritura del disco"; case ENAMETOOLONG: return "el nombre es demasiado largo";
    case EFBIG: return "el archivo es demasiado grande para ese disco"; case ENODEV: case ENXIO: return "el disco se ha desconectado"; case EINVAL: return "nombre no válido para ese disco";
    case ENOTEMPTY: return "la carpeta no está vacía"; case EBUSY: return "está en uso"; case EEXIST: return "ya existe"; }
    return QString::fromLocal8Bit(strerror(e));
}
// renombra sin pisar jamas: el nucleo lo garantiza; si el disco no lo admite, enlace duro o comprobacion previa
static int ponSinPisar(const QByteArray &a, const QByteArray &b) {
    if (syscall(SYS_renameat2, AT_FDCWD, a.constData(), AT_FDCWD, b.constData(), RENAME_NOREPLACE) == 0) return 0;
    if (errno != EINVAL && errno != ENOSYS && errno != ENOTSUP) return errno;
    struct stat s; if (lstat(a.constData(), &s)) return errno;
    if (S_ISREG(s.st_mode)) { if (link(a.constData(), b.constData()) == 0) { unlink(a.constData()); return 0; } if (errno == EEXIST) return EEXIST; }
    if (existe(b)) return EEXIST;
    return rename(a.constData(), b.constData()) ? errno : 0;
}
QStringList separaExt(const QString &n) {
    static const QStringList dobles{".tar.gz", ".tar.xz", ".tar.zst", ".tar.bz2", ".tar.lz4"};
    for (const QString &d : dobles) if (n.size() > d.size() && n.endsWith(d, Qt::CaseInsensitive)) return {n.left(n.size() - d.size()), n.right(d.size())};
    const int i = n.lastIndexOf('.'); if (i <= 0 || i == n.size() - 1 || n.size() - i > 9 || n.mid(i).contains(' ')) return {n, QString()};
    return {n.left(i), n.mid(i)};
}
QString nombreLibre(const QString &ruta) {
    if (!existe(cod(ruta))) return ruta;
    struct stat s; const bool dir = lstat(cod(ruta).constData(), &s) == 0 && S_ISDIR(s.st_mode);
    const int c = ruta.lastIndexOf('/'); const QString d = ruta.left(c + 1), n = ruta.mid(c + 1); QStringList p = dir ? QStringList{n, QString()} : separaExt(n);
    int k = 2; if (p[0].endsWith(')')) { const int a = p[0].lastIndexOf(" ("); bool ok; const int v = p[0].mid(a + 2, p[0].size() - a - 3).toInt(&ok); if (a > 0 && ok && v > 1 && v < 99999) { p[0] = p[0].left(a); k = v + 1; } }
    for (;; k++) { const QString r = d + p[0] + QString(" (%1)").arg(k) + p[1]; if (!existe(cod(r))) return r; }
}

void Trabajo::falla(const QByteArray &r, const QString &que, int e) { errores << QString("%1: %2%3").arg(dec(base(r)), que, e ? (que.isEmpty() ? "" : " ") + traduce(e) : QString()); }
void Trabajo::informa(bool ya) { const qint64 t = QDateTime::currentMSecsSinceEpoch(); if (avance && (ya || t - ultimo > CADA)) { ultimo = t; avance(hecho, total, dec(base(actual))); } }
void Trabajo::mide(const QByteArray &r) {
    if (cancelar) return; struct stat s; if (lstat(r.constData(), &s)) return; nArchivos++;
    if (S_ISREG(s.st_mode)) total += s.st_size; else if (S_ISDIR(s.st_mode)) { QVector<QByteArray> v; nombres(r, v); for (const auto &n : v) mide(une(r, n)); }
}
// solo contesta: carpeta personal, sus superiores, la raiz y cualquier carpeta de primer nivel del sistema
bool protegida(const QString &ruta) {
    const QByteArray r = limpia(cod(ruta)); if (r.isEmpty() || !r.startsWith('/') || r == "/") return true;
    const QByteArray h = real(limpia(qgetenv("HOME"))), x = une(real(padre(r)), base(r)); return x.count('/') < 2 || (h + '/').startsWith(x + '/');
}
// en las pruebas nada puede tocarse fuera de la carpeta de prueba
static bool fueraDeJaula(const QByteArray &r) {
#ifdef HYPER_PRUEBA
    for (const QByteArray &j : qgetenv("HYPER_JAULA").split(':')) if (j.contains("/scratchpad/") && (une(real(padre(r)), base(r)) + '/').startsWith(real(j) + '/')) return false;
    return true;
#else
    (void)r; return false;
#endif
}
bool Trabajo::prohibido(const QByteArray &r, const char *verbo) {
    if (protegida(dec(r)) || fueraDeJaula(r)) { falla(r, QString("no se puede %1 esta carpeta del sistema").arg(verbo)); return true; }
    struct stat a, b; if (lstat(r.constData(), &a) == 0 && S_ISDIR(a.st_mode) && stat(padre(r).constData(), &b) == 0 && a.st_dev != b.st_dev) { falla(r, QString("no se puede %1: es un disco montado").arg(verbo)); return true; }
    return false;
}
bool Trabajo::dentro(const QByteArray &s, const QByteArray &destDir) { struct stat a; if (lstat(s.constData(), &a) || !S_ISDIR(a.st_mode)) return false; return (real(destDir) + '/').startsWith(real(s) + '/'); }

Resp Trabajo::decide(const QByteArray &s, const QByteArray &d, const struct stat &a, const struct stat &b) {
    Conflicto c; c.origen = dec(s); c.destino = dec(d); c.origenDir = S_ISDIR(a.st_mode); c.destinoDir = S_ISDIR(b.st_mode); c.puede = c.origenDir == c.destinoDir;
    c.tamO = a.st_size; c.tamD = b.st_size; c.fO = a.st_mtim.tv_sec; c.fD = b.st_mtim.tv_sec;
    int &g = c.origenDir && c.destinoDir ? respDir : respArch;
    if (g >= 0 && !(g == Reemplazar && !c.puede)) return Resp(g);
    if (!pregunta) return Omitir;
    bool todos = false; Resp r = pregunta(c, &todos); if (r == Reemplazar && !c.puede) r = Omitir;
    if (todos && r != Cancelar) g = r;
    return r;
}
// decide que hacer si el destino ya existe. false = no seguir con este elemento
bool Trabajo::resuelve(const QByteArray &s, QByteArray &d, const struct stat &a, bool &reemplaza, bool &funde) {
    reemplaza = funde = false; struct stat b; if (!existe(d, &b)) return true;
    if (a.st_dev == b.st_dev && a.st_ino == b.st_ino && une(real(padre(s)), base(s)) != une(real(padre(d)), base(d))) { falla(s, "origen y destino son el mismo archivo"); omitidos++; return false; }
    switch (decide(s, d, a, b)) {
    case Cancelar: cancelar = true; return false;
    case Omitir: omitidos++; hecho += S_ISREG(a.st_mode) ? a.st_size : 0; return false;
    case Ambos: d = cod(nombreLibre(dec(d))); return true;
    case Reemplazar: fundido = true; if (S_ISDIR(a.st_mode)) funde = true; else reemplaza = true; return true; }
    return false;
}
// copia el contenido a un temporal junto al destino y lo coloca de una vez. 0 = bien, EEXIST = aparecio otro, -1 = ya informado
int Trabajo::contenido(const QByteArray &s, const QByteArray &d, const struct stat &a, bool reemplaza) {
    const QByteArray t = temporal(padre(d)); int e = 0;
    if (S_ISLNK(a.st_mode)) {
        QByteArray l(PATH_MAX + 1, 0); const ssize_t n = readlink(s.constData(), l.data(), PATH_MAX); if (n < 0) return errno; l.truncate(n);
        if (symlink(l.constData(), t.constData())) return errno;
        timespec h[2] = {a.st_atim, a.st_mtim}; utimensat(AT_FDCWD, t.constData(), h, AT_SYMLINK_NOFOLLOW);
    } else {
        int in = open(s.constData(), O_RDONLY | O_NOFOLLOW | O_CLOEXEC); if (in < 0) return errno;
        int out = open(t.constData(), O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC, 0600); if (out < 0) { e = errno; close(in); return e; }
        const qint64 antes = hecho; qint64 n = 0; struct stat i; fstat(in, &i);
        if (i.st_size > 0 && ioctl(out, FICLONE, in) == 0) { n = i.st_size; hecho += n; } // btrfs: copia instantanea que comparte bloques
        else {
            bool nucleo = true; QByteArray buf;
            while (!cancelar) {
                ssize_t k;
                if (nucleo) { k = copy_file_range(in, nullptr, out, nullptr, 8 << 20, 0); if (k < 0 && errno == EINTR) continue; if (k < 0 && n == 0 && errno != ENOSPC && errno != EIO && errno != EDQUOT) { nucleo = false; continue; } if (k == 0 && n < i.st_size) { nucleo = false; lseek(in, n, SEEK_SET); lseek(out, n, SEEK_SET); continue; } }
                else {
                    if (buf.isEmpty()) buf.resize(1 << 20);
                    k = read(in, buf.data(), buf.size()); if (k < 0 && errno == EINTR) continue;
                    for (ssize_t w = 0; k > 0 && w < k;) { const ssize_t x = write(out, buf.constData() + w, k - w); if (x < 0) { if (errno == EINTR) continue; k = -1; break; } w += x; }
                }
                if (k < 0) { e = errno; break; } if (k == 0) break;
                n += k; hecho += k; informa();
            }
        }
        struct stat f; fstat(in, &f);
        if (!e && !cancelar && (n < i.st_size || f.st_size != i.st_size || f.st_mtim.tv_nsec != i.st_mtim.tv_nsec || f.st_mtim.tv_sec != i.st_mtim.tv_sec)) { falla(s, "cambió mientras se copiaba; no se ha copiado"); e = -1; }
        if (!e && !cancelar) {
            QByteArray lista(4096, 0); const ssize_t m = flistxattr(in, lista.data(), lista.size());
            for (ssize_t p = 0; p < m;) { const char *k = lista.constData() + p; if (!strncmp(k, "user.", 5)) { QByteArray v(65536, 0); const ssize_t z = fgetxattr(in, k, v.data(), v.size()); if (z >= 0) (void)!fsetxattr(out, k, v.constData(), z, 0); } p += strlen(k) + 1; }
            (void)!fchmod(out, a.st_mode & 0777); timespec h[2] = {a.st_atim, a.st_mtim}; futimens(out, h);
        }
        close(in); if (close(out) && !e) e = errno;
        if (e || cancelar) { unlink(t.constData()); hecho = antes; return e ? e : ECANCELED; }
    }
    if (reemplaza) { struct stat b; if (existe(d, &b) && S_ISDIR(b.st_mode)) e = EISDIR; else e = rename(t.constData(), d.constData()) ? errno : 0; }
    else e = ponSinPisar(t, d);
    if (e) unlink(t.constData());
    return e;
}
// true solo si TODO el arbol quedo copiado
bool Trabajo::copiaArbol(const QByteArray &s, QByteArray &d) {
    if (cancelar) return false; actual = s; informa(); struct stat a; if (lstat(s.constData(), &a)) { falla(s, "", errno); return false; }
    if (!S_ISREG(a.st_mode) && !S_ISDIR(a.st_mode) && !S_ISLNK(a.st_mode)) { falla(s, "es un archivo especial del sistema y no se copia"); return false; }
    for (;;) {
        bool re, fu; if (!resuelve(s, d, a, re, fu)) return false;
        if (!S_ISDIR(a.st_mode)) {
            const int e = contenido(s, d, a, re); if (e == EEXIST) continue; if (e) { if (e > 0 && e != ECANCELED) falla(s, "no se pudo copiar:", e); return false; }
            if (registra) copiados << Copiado{s, d, a, false};
            return true;
        }
        QVector<QByteArray> v; if (!nombres(s, v)) { falla(s, "no se pudo leer:", errno); return false; }
        if (!fu && mkdir(d.constData(), 0700)) { if (errno == EEXIST) continue; falla(s, "no se pudo crear la carpeta:", errno); return false; }
        bool bien = true; for (const auto &n : v) { QByteArray h = une(d, n); if (!copiaArbol(une(s, n), h)) bien = false; if (cancelar) { bien = false; break; } }
        if (!fu) { chmod(d.constData(), a.st_mode & 0777); timespec h[2] = {a.st_atim, a.st_mtim}; utimensat(AT_FDCWD, d.constData(), h, 0); }
        if (registra) copiados << Copiado{s, d, a, true};
        return bien;
    }
}
bool Trabajo::mueveUno(const QByteArray &s, QByteArray &d) {
    if (cancelar) return false; actual = s; informa(); struct stat a; if (lstat(s.constData(), &a)) { falla(s, "", errno); return false; }
    for (;;) {
        bool re, fu; if (!resuelve(s, d, a, re, fu)) return false;
        if (fu) {
            QVector<QByteArray> v; if (!nombres(s, v)) { falla(s, "no se pudo leer:", errno); return false; }
            bool bien = true; for (const auto &n : v) { QByteArray h = une(d, n); if (!mueveUno(une(s, n), h)) bien = false; if (cancelar) return false; }
            if (bien && rmdir(s.constData())) { falla(s, "", errno); bien = false; } // rmdir solo quita carpetas vacias
            return bien;
        }
        int e; if (re) { struct stat b; e = existe(d, &b) && S_ISDIR(b.st_mode) ? EISDIR : rename(s.constData(), d.constData()) ? errno : 0; } else e = ponSinPisar(s, d);
        if (!e) return true; if (e == EEXIST) continue;
        if (e != EXDEV) { falla(s, "no se pudo mover:", e); return false; }
        // otro disco: copiar todo, guardar de verdad, comprobar y solo entonces quitar el original
        copiados.clear(); registra = true; const int ra = respArch; if (re) respArch = Reemplazar; const bool bien = copiaArbol(s, d); if (re) respArch = ra; registra = false;
        if (cancelar) return false; // los originales siguen todos en su sitio
        int fd = open(padre(d).constData(), O_RDONLY | O_DIRECTORY | O_CLOEXEC); const bool guardado = fd >= 0 && syncfs(fd) == 0; if (fd >= 0) close(fd);
        if (!guardado) { falla(s, "no se pudo asegurar la copia en el disco; el original se conserva"); return false; }
        bool todo = bien;
        for (const auto &c : std::as_const(copiados)) {
            struct stat x, y;
            if (c.dir) { if (rmdir(c.src.constData()) && errno != ENOTEMPTY && errno != EEXIST) { falla(c.src, "copiado, pero no se pudo quitar el original:", errno); todo = false; } continue; }
            const bool igual = existe(c.dst, &y) && existe(c.src, &x) && x.st_ino == c.s.st_ino && x.st_size == c.s.st_size && x.st_mtim.tv_sec == c.s.st_mtim.tv_sec && x.st_mtim.tv_nsec == c.s.st_mtim.tv_nsec && (!S_ISREG(y.st_mode) || y.st_size == x.st_size);
            if (!igual) { falla(c.src, "cambió durante el traslado; el original se conserva"); todo = false; }
            else if (unlink(c.src.constData())) { falla(c.src, "copiado, pero no se pudo quitar el original:", errno); todo = false; }
        }
        copiados.clear(); return todo && !existe(s);
    }
}
static bool cabe(Trabajo &t, const QByteArray &destino) { struct statvfs v; if (statvfs(destino.constData(), &v)) return true; if (qint64(v.f_bavail) * qint64(v.f_frsize) >= t.total) return true; t.errores << "No hay espacio suficiente en el destino. No se ha cambiado nada."; return false; }

void Trabajo::copia(const QStringList &rutas, const QString &destino) {
    const QByteArray D = limpia(cod(destino)); struct stat z; if (stat(D.constData(), &z) || !S_ISDIR(z.st_mode)) { falla(D, "la carpeta de destino no existe"); return; }
    bool otro = false; for (const QString &r : rutas) { const QByteArray s = limpia(cod(r)); struct stat a; if (!lstat(s.constData(), &a) && a.st_dev != z.st_dev) otro = true; mide(s); }
    if (otro && !cabe(*this, D)) return;
    for (const QString &r : rutas) {
        if (cancelar) break; const QByteArray s = limpia(cod(r)); if (dentro(s, D)) { falla(s, "no se puede copiar una carpeta dentro de sí misma"); continue; }
        QByteArray d = une(D, base(s)); if (real(padre(s)) == real(D)) d = cod(nombreLibre(dec(d))); // duplicar en la misma carpeta
        if (copiaArbol(s, d)) hechos << Par{dec(s), dec(d), {}};
    }
    informa(true);
}
void Trabajo::mueve(const QStringList &rutas, const QString &destino) {
    const QByteArray D = limpia(cod(destino)); struct stat z; if (stat(D.constData(), &z) || !S_ISDIR(z.st_mode)) { falla(D, "la carpeta de destino no existe"); return; }
    bool otro = false; for (const QString &r : rutas) { const QByteArray s = limpia(cod(r)); struct stat a; if (!lstat(s.constData(), &a) && a.st_dev != z.st_dev) { otro = true; mide(s); } }
    if (otro && !cabe(*this, D)) return;
    for (const QString &r : rutas) {
        if (cancelar) break; const QByteArray s = limpia(cod(r)); if (prohibido(s, "mover")) continue; if (real(padre(s)) == real(D)) continue;
        if (dentro(s, D)) { falla(s, "no se puede mover una carpeta dentro de sí misma"); continue; }
        QByteArray d = une(D, base(s)); if (mueveUno(s, d)) hechos << Par{dec(s), dec(d), {}};
    }
    informa(true);
}
void Trabajo::mueveA(const QVector<Par> &pares) {
    for (const Par &p : pares) {
        if (cancelar) break; const QByteArray s = limpia(cod(p.a)); QByteArray d = limpia(cod(p.b)); if (prohibido(s, "mover")) continue;
        if (!QDir().mkpath(dec(padre(d)))) { falla(d, "no se pudo crear la carpeta original"); continue; }
        if (dentro(s, padre(d))) { falla(s, "no se puede mover una carpeta dentro de sí misma"); continue; }
        if (mueveUno(s, d)) hechos << Par{p.a, dec(d), p.info};
    }
}
void Trabajo::restaura(const QVector<Par> &items) {
    mueveA(items); for (const Par &p : std::as_const(hechos)) if (!p.info.isEmpty() && p.info.endsWith(".trashinfo") && !existe(cod(p.a))) unlink(cod(p.info).constData());
}
static QByteArray datos() { QByteArray x = qgetenv("XDG_DATA_HOME"); return x.startsWith('/') ? x : qgetenv("HOME") + "/.local/share"; }
static bool carpetaPropia(const QByteArray &r) { struct stat s; if (mkdir(r.constData(), 0700) && errno != EEXIST) return false; return lstat(r.constData(), &s) == 0 && S_ISDIR(s.st_mode) && s.st_uid == getuid(); }
void Trabajo::papelera(const QStringList &rutas) {
    const QByteArray casa = datos() + "/Trash"; QDir().mkpath(dec(datos())); total = rutas.size();
    for (const QString &r : rutas) {
        if (cancelar) break; const QByteArray s = limpia(cod(r)); actual = s; struct stat a, t; if (lstat(s.constData(), &a)) { falla(s, "", errno); continue; }
        if (prohibido(s, "eliminar")) continue; if ((real(padre(s)) + '/').contains("/Trash/files/") || (real(padre(s)) + '/').contains("/.Trash-")) { falla(s, "ya está en la papelera"); continue; }
        QByteArray P, camino = real(padre(s)); const QByteArray abs = une(camino, base(s)); QByteArray guarda = abs;
        if (carpetaPropia(casa) && lstat(casa.constData(), &t) == 0 && t.st_dev == a.st_dev) P = casa;
        else { // papelera propia del otro disco
            struct stat c; while (camino != "/") { if (stat(padre(camino).constData(), &c) || c.st_dev != a.st_dev) break; camino = padre(camino); }
            P = une(camino, ".Trash-" + QByteArray::number(getuid())); if (!carpetaPropia(P)) { falla(s, "este disco no admite papelera"); continue; }
            guarda = abs.mid(camino == "/" ? 1 : camino.size() + 1);
        }
        if (!carpetaPropia(P + "/files") || !carpetaPropia(P + "/info")) { falla(s, "no se pudo preparar la papelera"); continue; }
        const QByteArray txt = "[Trash Info]\nPath=" + QUrl::toPercentEncoding(dec(guarda), "/") + "\nDeletionDate=" + QDateTime::currentDateTime().toString("yyyy-MM-ddThh:mm:ss").toLatin1() + "\n";
        const QStringList pz = S_ISDIR(a.st_mode) ? QStringList{dec(base(s)), QString()} : separaExt(dec(base(s))); bool bien = false; int e = 0;
        for (int k = 1; k < 100000 && !bien && !e; k++) {
            const QByteArray n = k == 1 ? base(s) : cod(pz[0] + "." + QString::number(k) + pz[1]), inf = P + "/info/" + n + ".trashinfo", des = P + "/files/" + n;
            const int fd = open(inf.constData(), O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC, 0600); if (fd < 0) { if (errno == EEXIST) continue; e = errno; break; }
            const bool w = write(fd, txt.constData(), txt.size()) == txt.size(); if (close(fd) || !w) { unlink(inf.constData()); e = ENOSPC; break; }
            const int m = ponSinPisar(s, des); if (!m) { bien = true; hechos << Par{dec(s), dec(des), dec(inf)}; break; }
            unlink(inf.constData()); if (m != EEXIST) e = m;
        }
        if (!bien) falla(s, "no se pudo enviar a la papelera:", e ? e : EEXIST);
        hecho++; informa();
    }
}
bool Trabajo::borraEn(int dirfd, const QByteArray &n, dev_t dev, const QByteArray &ruta) {
    if (cancelar || fueraDeJaula(ruta)) return false; struct stat s; if (fstatat(dirfd, n.constData(), &s, AT_SYMLINK_NOFOLLOW)) { falla(ruta, "", errno); return false; }
    actual = ruta; hecho++; informa();
    if (!S_ISDIR(s.st_mode)) { if (unlinkat(dirfd, n.constData(), 0)) { falla(ruta, "no se pudo eliminar:", errno); return false; } return true; } // un enlace se quita, su destino no se toca
    if (s.st_dev != dev) { falla(ruta, "es un disco montado y no se elimina"); return false; }
    const int fd = openat(dirfd, n.constData(), O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC); if (fd < 0) { falla(ruta, "no se pudo eliminar:", errno); return false; }
    struct stat c; if (fstat(fd, &c) || c.st_ino != s.st_ino || c.st_dev != s.st_dev) { close(fd); falla(ruta, "cambió mientras se eliminaba"); return false; }
    QVector<QByteArray> v; const int copia = fcntl(fd, F_DUPFD_CLOEXEC, 0); bool bien = copia >= 0 && nombres(copia, v);
    for (const auto &h : v) if (!borraEn(fd, h, dev, une(ruta, h))) { bien = false; if (cancelar) break; }
    close(fd); if (!bien) return false;
    if (unlinkat(dirfd, n.constData(), AT_REMOVEDIR)) { falla(ruta, "no se pudo eliminar:", errno); return false; } return true;
}
void Trabajo::borra(const QStringList &rutas) {
    for (const QString &r : rutas) mide(limpia(cod(r))); total = nArchivos;
    for (const QString &r : rutas) {
        if (cancelar) break; const QByteArray s = limpia(cod(r)); if (prohibido(s, "eliminar")) continue;
        struct stat a; if (lstat(s.constData(), &a)) { falla(s, "", errno); continue; }
        const int fd = open(padre(s).constData(), O_RDONLY | O_DIRECTORY | O_CLOEXEC); if (fd < 0) { falla(s, "", errno); continue; }
        if (borraEn(fd, base(s), a.st_dev, s)) hechos << Par{dec(s), {}, {}}; close(fd);
    }
    informa(true);
}
bool Trabajo::corre(const QStringList &args, const QString &dir, const QString &vigila, QString *salida) {
    QProcess p; p.setWorkingDirectory(dir); p.setStandardInputFile(QProcess::nullDevice()); p.setProcessChannelMode(QProcess::MergedChannels);
    QProcessEnvironment e = QProcessEnvironment::systemEnvironment(); e.insert("LC_ALL", "C.UTF-8"); p.setProcessEnvironment(e); QByteArray s;
    p.start("bsdtar", args); if (!p.waitForStarted(5000)) { *salida = "falta bsdtar"; return false; }
    while (p.state() != QProcess::NotRunning) { p.waitForFinished(120); s += p.readAll(); s = s.right(4000); if (!vigila.isEmpty()) hecho = QFileInfo(vigila).size(); informa(); if (cancelar) { p.kill(); p.waitForFinished(3000); return false; } }
    s += p.readAll(); *salida = QString::fromUtf8(s).trimmed(); return p.exitStatus() == QProcess::NormalExit && p.exitCode() == 0;
}
void Trabajo::comprime(const QStringList &rutas, const QString &destino, const QString &nombre) {
    const QStringList pz = separaExt(nombre); const QByteArray t = temporal(cod(destino)) + cod(pz[1]); QStringList a{"-c", "-a", "-f", dec(t)}; actual = cod(nombre);
    for (const QString &r : rutas) { const QByteArray s = limpia(cod(r)); const QString n = dec(base(s)); a << "-C" << dec(padre(s)) << (n.startsWith('-') || n.startsWith('@') ? "./" + n : n); }
    QString sal; const bool ok = corre(a, destino, dec(t), &sal);
    if (!ok) { unlink(t.constData()); if (!cancelar) errores << "No se pudo comprimir: " + sal.section('\n', -1); return; }
    for (;;) { const QByteArray f = cod(nombreLibre(destino + "/" + nombre)); const int e = ponSinPisar(t, f); if (e == EEXIST) continue; if (e) { unlink(t.constData()); falla(f, "", e); } else hechos << Par{{}, dec(f), {}}; return; }
}
void Trabajo::extrae(const QString &archivo, const QString &destino) {
    const QByteArray t = temporal(cod(destino)); actual = cod(archivo); if (mkdir(t.constData(), 0700)) { falla(t, "no se puede escribir aquí:", errno); return; }
    QString sal; const bool ok = corre({"-x", "-f", archivo, "-C", dec(t), "--no-same-owner"}, destino, {}, &sal); QVector<QByteArray> v; if (ok) nombres(t, v);
    if (!ok || v.isEmpty()) {
        const int fd = open(padre(t).constData(), O_RDONLY | O_DIRECTORY | O_CLOEXEC); struct stat s; const bool c = cancelar.exchange(false); if (fd >= 0 && !lstat(t.constData(), &s)) borraEn(fd, base(t), s.st_dev, t); if (fd >= 0) close(fd); cancelar = c;
        if (!c) errores << (sal.contains("assphrase") || sal.contains("ncrypt") ? "El archivo tiene contraseña. Ábrelo con el gestor de comprimidos." : ok ? "El archivo está vacío." : "No se pudo extraer: " + sal.section('\n', -1)); return;
    }
    const bool una = v.size() == 1; const QByteArray de = una ? une(t, v[0]) : t; if (!una) chmod(t.constData(), 0755);
    for (;;) {
        const QByteArray f = cod(nombreLibre(destino + "/" + (una ? dec(v[0]) : separaExt(QFileInfo(archivo).fileName())[0]))); const int e = ponSinPisar(de, f); if (e == EEXIST) continue;
        if (e) falla(f, "", e); else hechos << Par{{}, dec(f), {}}; if (una) rmdir(t.constData()); return; }
}
static QString valida(const QString &n) { if (n.isEmpty() || n == "." || n == "..") return "Escribe un nombre"; if (n.contains('/') || n.contains(QChar(0))) return "El nombre no puede llevar /"; if (cod(n).size() > 255) return "El nombre es demasiado largo"; return {}; }
QString renombra(const QString &ruta, const QString &nuevo, QString *final) {
    if (const QString v = valida(nuevo); !v.isEmpty()) return v; const QByteArray s = limpia(cod(ruta)), d = une(padre(s), cod(nuevo)); if (s == d) { *final = ruta; return {}; }
    if (protegida(ruta)) return "No se puede renombrar esta carpeta del sistema";
    struct stat a, b; int e; if (existe(s, &a) && existe(d, &b) && a.st_ino == b.st_ino && a.st_dev == b.st_dev && s.toLower() == d.toLower() && a.st_nlink == 1) e = rename(s.constData(), d.constData()) ? errno : 0; // solo cambia mayusculas en FAT
    else e = ponSinPisar(s, d);
    if (e == EEXIST) return "Ya existe «" + nuevo + "»"; if (e) return "No se pudo renombrar: " + traduce(e); *final = dec(d); return {};
}
QString creaCarpeta(const QString &dir, const QString &nombre, QString *final) { if (const QString v = valida(nombre); !v.isEmpty()) return v; for (;;) { const QString r = nombreLibre(QDir::cleanPath(dir + "/" + nombre)); if (!mkdir(cod(r).constData(), 0777)) { *final = r; return {}; } if (errno != EEXIST) return "No se pudo crear: " + traduce(errno); } }
QString creaArchivo(const QString &dir, const QString &nombre, QString *final) { if (const QString v = valida(nombre); !v.isEmpty()) return v; for (;;) { const QString r = nombreLibre(QDir::cleanPath(dir + "/" + nombre)); const int fd = open(cod(r).constData(), O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC, 0666); if (fd >= 0) { close(fd); *final = r; return {}; } if (errno != EEXIST) return "No se pudo crear: " + traduce(errno); } }
QVector<EnPapelera> listaPapelera(const QStringList &volumenes) {
    QVector<EnPapelera> v; QVector<QPair<QByteArray, QByteArray>> ps{{datos() + "/Trash", ""}}; for (const QString &x : volumenes) ps.append({une(cod(x), ".Trash-" + QByteArray::number(getuid())), cod(x)});
    for (const auto &p : ps) {
        QVector<QByteArray> n; nombres(p.first + "/files", n);
        for (const auto &x : n) {
            EnPapelera e; e.archivo = dec(p.first + "/files/" + x); const QByteArray inf = p.first + "/info/" + x + ".trashinfo"; QFile f(dec(inf));
            if (f.open(QIODevice::ReadOnly)) { e.info = dec(inf); const auto ls = f.read(65536).split('\n'); for (const auto &l : ls) { if (l.startsWith("Path=")) { const QByteArray q = QByteArray::fromPercentEncoding(l.mid(5)); e.original = dec(q.startsWith('/') ? q : une(p.second, q)); } else if (l.startsWith("DeletionDate=")) e.fecha = QDateTime::fromString(QString::fromLatin1(l.mid(13)), Qt::ISODate).toSecsSinceEpoch(); } }
            v << e;
        }
    }
    return v;
}
static qint64 suma(int fd, dev_t dev, std::atomic<bool> *para, int *n) { // consume fd
    DIR *d = fdopendir(fd); if (!d) { close(fd); return 0; } qint64 t = 0;
    while (dirent *e = readdir(d)) { if (para && *para) break; if (!strcmp(e->d_name, ".") || !strcmp(e->d_name, "..")) continue; struct stat s; if (fstatat(dirfd(d), e->d_name, &s, AT_SYMLINK_NOFOLLOW)) continue; if (n) ++*n;
        if (S_ISDIR(s.st_mode)) { if (s.st_dev == dev) { const int f = openat(dirfd(d), e->d_name, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC); if (f >= 0) t += suma(f, dev, para, n); } } else if (S_ISREG(s.st_mode)) t += s.st_size; }
    closedir(d); return t;
}
qint64 tamano(const QString &r, std::atomic<bool> *para, int *n) { struct stat s; const QByteArray b = cod(r); if (lstat(b.constData(), &s)) return 0; if (!S_ISDIR(s.st_mode)) { if (n) ++*n; return s.st_size; } const int f = open(b.constData(), O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC); return f < 0 ? 0 : suma(f, s.st_dev, para, n); }
}
