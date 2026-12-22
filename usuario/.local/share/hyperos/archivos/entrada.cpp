#include "entrada.h"
#include <QFile>
#include <QHash>
#include <QLocale>
#include <QSet>
#include <cerrno>
#include <cstring>
#include <ctime>
#include <dirent.h>
#include <fcntl.h>
#include <sys/stat.h>
#include <unistd.h>

QString extDe(const QString &n) { const int i = n.lastIndexOf('.'); return i > 0 && n.size() - i <= 9 ? n.mid(i + 1).toLower() : QString(); }
Tipo tipoDe(const QString &n, uint modo) {
    if (S_ISDIR(modo)) return Carpeta;
    static const QHash<QString, Tipo> t = [] {
        QHash<QString, Tipo> h; auto p = [&](Tipo x, const char *l) { for (const QString &e : QString(l).split(' ')) h[e] = x; };
        p(Imagen, "jpg jpeg png gif webp bmp svg heic heif avif jxl tif tiff ico ppm xpm raw dng cr2 nef"); p(Video, "mp4 mkv webm avi mov m4v mpg mpeg 3gp flv wmv ogv"); p(Audio, "mp3 flac ogg oga opus m4a aac wav wma aiff mid midi");
        p(Comprimido, "zip rar 7z tar gz xz zst bz2 tgz txz tbz lz4 lzma cab"); p(Pdf, "pdf"); p(Doc, "doc docx odt rtf pages epub mobi"); p(Hoja, "xls xlsx ods csv tsv numbers"); p(Presenta, "ppt pptx odp key");
        p(Texto, "txt md log nfo srt ini conf cfg"); p(Codigo, "c h cpp hpp cc py js mjs jsx ts tsx html htm css scss json xml yml yaml toml sh bash zsh fish rs go java kt swift rb php lua sql qml vue svelte ipynb pl r dart cs gradle cmake");
        p(Ejecutable, "desktop appimage run bin exe msi apk deb rpm jar so"); p(Fuente, "ttf otf woff woff2 ttc"); p(Disco, "iso img qcow2 vdi vmdk"); return h; }();
    const QString e = extDe(n); if (auto i = t.constFind(e); i != t.constEnd()) return *i;
    if (e.isEmpty() && (modo & 0111)) return Ejecutable; return e.isEmpty() ? Texto : Otro;
}
static bool rellena(int fd, const char *n, const QByteArray &dir, Entrada &e) {
    struct stat l, s; if (fstatat(fd, n, &l, AT_SYMLINK_NOFOLLOW)) return false; s = l; e.enlace = S_ISLNK(l.st_mode); if (e.enlace && fstatat(fd, n, &s, 0)) s = l;
    e.nombre = QFile::decodeName(n); e.ruta = QFile::decodeName(dir.endsWith('/') ? dir + n : dir + '/' + n); e.dir = S_ISDIR(s.st_mode); e.tam = e.dir ? 0 : s.st_size; e.fecha = s.st_mtim.tv_sec; e.oculto = n[0] == '.'; e.tipo = tipoDe(e.nombre, s.st_mode); return true;
}
static bool punto(const char *n) { return !strcmp(n, ".") || !strcmp(n, "..") || !strncmp(n, ".hyper-", 7); }
Lista leeCarpeta(const QString &ruta, QString *error) {
    Lista v; const QByteArray r = QFile::encodeName(ruta); DIR *d = opendir(r.constData());
    if (!d) { *error = errno == EACCES ? "No tienes permiso para ver esta carpeta" : errno == ENOENT ? "Esta carpeta ya no existe" : errno == ENOTDIR ? "No es una carpeta" : QString("No se pudo abrir: ") + strerror(errno); return v; }
    while (dirent *e = readdir(d)) { if (punto(e->d_name)) continue; Entrada x; if (rellena(dirfd(d), e->d_name, r, x)) v << x; }
    closedir(d); return v;
}
int cuenta(const QString &ruta, bool ocultos) { DIR *d = opendir(QFile::encodeName(ruta).constData()); if (!d) return -2; int n = 0; while (dirent *e = readdir(d)) if (e->d_name[0] != '.' || (ocultos && !punto(e->d_name))) n++; closedir(d); return n; }
// carpetas internas de programas: no son archivos del usuario
static bool ruido(const char *n) { static const QSet<QByteArray> s{"node_modules", "__pycache__", "target", "venv", "build", "dist", "vendor", "cache", "Cache"}; return s.contains(n); }
using Visita = std::function<void(int, const char *, const QByteArray &, bool)>;
static void anda(const QByteArray &dir, dev_t dev, int prof, bool ocultos, std::atomic<bool> *para, int &n, const Visita &f) {
    if (*para || prof > 24 || n > 400000) return; const int fd = open(dir.constData(), O_RDONLY | O_DIRECTORY | (prof ? O_NOFOLLOW : 0) | O_CLOEXEC); if (fd < 0) return; struct stat s; if (fstat(fd, &s) || (s.st_dev != dev && prof)) { close(fd); return; }
    DIR *d = fdopendir(fd); if (!d) { close(fd); return; } QVector<QByteArray> sub;
    while (dirent *e = readdir(d)) {
        if (*para) break; if (punto(e->d_name) || (!ocultos && e->d_name[0] == '.')) continue; n++;
        bool esDir = e->d_type == DT_DIR; if (e->d_type == DT_UNKNOWN) { struct stat x; esDir = !fstatat(dirfd(d), e->d_name, &x, AT_SYMLINK_NOFOLLOW) && S_ISDIR(x.st_mode); }
        f(dirfd(d), e->d_name, dir, esDir); if (esDir && !ruido(e->d_name)) sub << (dir.endsWith('/') ? dir + e->d_name : dir + '/' + e->d_name);
    }
    closedir(d); for (const auto &x : sub) anda(x, dev, prof + 1, ocultos, para, n, f);
}
Lista indexa(const QString &raiz, std::atomic<bool> *para) {
    Lista v; const QByteArray r = QFile::encodeName(raiz); struct stat s; if (stat(r.constData(), &s)) return v; int n = 0;
    anda(r, s.st_dev, 0, false, para, n, [&](int fd, const char *nom, const QByteArray &d, bool dir) {
        if (dir) return; const Tipo t = tipoDe(QFile::decodeName(nom), 0); if (t == Codigo || t == Otro || t == Ejecutable || t == Fuente || t == Disco) return;
        Entrada e; if (rellena(fd, nom, d, e) && !e.dir && !e.enlace && e.tipo != Ejecutable) { e.extra = QFile::decodeName(d.mid(d.lastIndexOf('/') + 1)); v << e; } });
    return v;
}
void buscaEn(const QString &raiz, const QString &texto, bool ocultos, std::atomic<bool> *para, const std::function<void(const Lista &)> &lote) {
    const QStringList ps = llano(texto).split(' ', Qt::SkipEmptyParts); Lista v; const QByteArray r = QFile::encodeName(raiz); struct stat s; if (ps.isEmpty() || stat(r.constData(), &s)) { lote(v); return; }
    int n = 0, ya = 0; timespec a; clock_gettime(CLOCK_MONOTONIC, &a); auto ms = [&] { timespec b; clock_gettime(CLOCK_MONOTONIC, &b); return (b.tv_sec - a.tv_sec) * 1000 + (b.tv_nsec - a.tv_nsec) / 1000000; };
    anda(r, s.st_dev, 0, ocultos, para, n, [&](int fd, const char *nom, const QByteArray &d, bool) {
        if (v.size() >= 2000) return; const QString q = llano(QFile::decodeName(nom)); bool si = true; for (const auto &p : ps) if (!q.contains(p)) { si = false; break; }
        if (si) { Entrada e; if (rellena(fd, nom, d, e)) { e.extra = QFile::decodeName(d); v << e; } } if (v.size() > ya && ms() > 250) { ya = v.size(); clock_gettime(CLOCK_MONOTONIC, &a); lote(v); } });
    if (!*para) lote(v);
}
QString llano(const QString &s) { QString o; o.reserve(s.size()); const QString d = s.normalized(QString::NormalizationForm_D); for (const QChar c : d) if (c.category() != QChar::Mark_NonSpacing) o += c.toLower(); return o; }
QString tamTexto(qint64 b) { static const QLocale l(QLocale::Spanish, QLocale::Colombia); if (b < 1024) return QString::number(b) + " B"; double x = b; int i = -1; while (x >= 1024 && i < 4) { x /= 1024; i++; } return l.toString(x, 'f', x < 10 ? 2 : x < 100 ? 1 : 0) + QStringList{" KB", " MB", " GB", " TB", " PB"}[i]; }
QString nombreTipo(const Entrada &e) {
    static const char *n[] = {"Carpeta", "Imagen", "Vídeo", "Audio", "Archivo comprimido", "Documento PDF", "Documento", "Hoja de cálculo", "Presentación", "Texto", "Código", "Programa", "Fuente", "Imagen de disco", "Archivo"};
    const QString x = extDe(e.nombre).toUpper(); return QString(e.enlace ? "Acceso directo a " : "") + n[e.tipo] + (x.isEmpty() || e.dir || e.tipo == Pdf ? "" : " " + x);
}
