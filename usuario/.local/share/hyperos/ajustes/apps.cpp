#include <gio/gio.h>
#include <gio/gdesktopappinfo.h>
#include "apps.h"
#include "nucleo.h"
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QHash>
#include <QSaveFile>
#include <QStandardPaths>
#include <algorithm>
Apps *Apps::uno() { static auto *a = new Apps; return a; }
static QString cfg() { return QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation); }
static QString u(const char *s) { return QString::fromUtf8(s ? s : ""); }
static QString icono(GAppInfo *a) { QString r; if (GIcon *i = g_app_info_get_icon(a)) { char *s = g_icon_to_string(i); r = u(s); g_free(s); } return r; }
static QVariantMap mapa(GAppInfo *a) { const QString n = u(g_app_info_get_display_name(a)); return {{"id", u(g_app_info_get_id(a))}, {"nombre", n}, {"icono", icono(a)}, {"desc", u(g_app_info_get_description(a))}}; }
static bool porNombre(const QVariant &a, const QVariant &b) { return a.toMap()["nombre"].toString().localeAwareCompare(b.toMap()["nombre"].toString()) < 0; }
void Apps::relee() {
    lis.clear(); GList *l = g_app_info_get_all(); for (GList *p = l; p; p = p->next) { auto *a = G_APP_INFO(p->data); if (!g_app_info_should_show(a)) continue; QVariantMap m = mapa(a); m["b"] = ::llano(m["nombre"].toString() + " " + u(g_app_info_get_name(a)) + " " + (G_IS_DESKTOP_APP_INFO(a) ? u(g_desktop_app_info_get_generic_name(G_DESKTOP_APP_INFO(a))) : QString())); lis << m; }
    g_list_free_full(l, g_object_unref); std::sort(lis.begin(), lis.end(), porNombre); Q_EMIT cambia();
}
QVariantMap Apps::ficha(const QString &id) {
    GDesktopAppInfo *d = g_desktop_app_info_new(id.toUtf8().constData()); if (!d) return {}; QVariantMap m = mapa(G_APP_INFO(d)); const QString f = u(g_desktop_app_info_get_filename(d)); m["archivo"] = f; m["generico"] = u(g_desktop_app_info_get_generic_name(d)); m["exe"] = u(g_app_info_get_executable(G_APP_INFO(d))); g_object_unref(d);
    corre("pacman", {"-Qoq", QFileInfo(f).canonicalFilePath()}, [this, id](int c, const QString &p) { if (c || p.isEmpty()) { Q_EMIT paquete(id, "local"); return; } corre("env", {"LC_ALL=C", "pacman", "-Qi", p.section('\n', 0, 0)}, [this, id](int c, const QString &t) { if (c) return; QString n, v, s; for (const QString &l : t.split('\n')) { const QString k = l.section(':', 0, 0).trimmed(), x = l.section(':', 1).trimmed(); if (k == "Name") n = x; else if (k == "Version") v = x; else if (k == "Installed Size") s = x; } s.replace('.', ','); Q_EMIT paquete(id, n + "\n" + v + "\n" + s); }); }); return m;
}
void Apps::abre(const QString &id) { GDesktopAppInfo *d = g_desktop_app_info_new(id.toUtf8().constData()); if (!d) return; const QString n = u(g_app_info_get_display_name(G_APP_INFO(d))); escribe("abrir «" + n + "»", [&] { GError *e = nullptr; if (!g_app_info_launch(G_APP_INFO(d), nullptr, nullptr, &e)) { Nucleo::uno()->avisa("No se pudo abrir «" + n + "»", true); g_clear_error(&e); } }); g_object_unref(d); }

// ---- predeterminadas
struct Papel { const char *id, *nombre, *icono, *color, *ayudante; QList<const char *> tipos; };
static const QList<Papel> &papeles() { static const QList<Papel> p{
    {"web", "Navegador", "language", "#3482ff", "WebBrowser", {"x-scheme-handler/https", "x-scheme-handler/http", "text/html", "application/xhtml+xml"}}, {"archivos", "Archivos", "folder", "#ffb21d", "FileManager", {"inode/directory"}}, {"terminal", "Terminal", "terminal", "#5b6b80", "TerminalEmulator", {}}, {"correo", "Correo", "mail", "#3482ff", "MailReader", {"x-scheme-handler/mailto"}},
    {"fotos", "Imágenes", "image", "#7561ff", nullptr, {"image/jpeg", "image/png", "image/webp", "image/gif", "image/bmp"}}, {"video", "Vídeos", "movie", "#fa382e", nullptr, {"video/mp4", "video/x-matroska", "video/webm", "video/quicktime", "video/x-msvideo"}}, {"musica", "Música", "music_note", "#ff7a2b", nullptr, {"audio/mpeg", "audio/flac", "audio/ogg", "audio/mp4", "audio/x-wav"}}, {"pdf", "Documentos PDF", "picture_as_pdf", "#fa382e", nullptr, {"application/pdf"}}}; return p; }
static const Papel *papel(const QString &id) { for (const Papel &p : papeles()) if (id == p.id) return &p; return nullptr; }
static QMap<QString, QString> leeIni(const QString &f) { QMap<QString, QString> m; QFile a(f); if (!a.open(QIODevice::ReadOnly)) return m; bool en = true; for (const QString &l : QString::fromUtf8(a.readAll()).split('\n')) { if (l.startsWith('[')) { en = l.startsWith("[Desktop Entry]"); continue; } const qsizetype i = l.indexOf('='); if (en && i > 0 && !l.startsWith('#')) m[l.left(i).trimmed()] = l.mid(i + 1).trimmed(); } return m; }
static QStringList dirsAyudantes() { return {QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) + "/xfce4/helpers", "/usr/local/share/xfce4/helpers", "/usr/share/xfce4/helpers"}; }
struct Ayudante { QString id, nombre, icono, exe; };
static QList<Ayudante> ayudantes(const QString &cat) { // solo los que tienen su programa instalado
    QList<Ayudante> r; QStringList ya; for (const QString &d : dirsAyudantes()) for (const QString &f : QDir(d).entryList({"*.desktop"}, QDir::Files)) { const QString id = f.chopped(8); if (ya.contains(id)) continue; const auto m = leeIni(d + "/" + f); if (m["X-XFCE-Category"] != cat) continue; ya << id; for (const QString &b : (m["X-XFCE-Binaries"].isEmpty() ? m["X-XFCE-Commands"] : m["X-XFCE-Binaries"]).split(';', Qt::SkipEmptyParts)) { const QString e = QStandardPaths::findExecutable(b.section(' ', 0, 0)); if (!e.isEmpty()) { r << Ayudante{id, m["Name"], m["Icon"], e}; break; } } } return r; }
static QMap<QString, QString> &rc() { static QMap<QString, QString> m = leeIni(cfg() + "/xfce4/helpers.rc"); return m; }
static QHash<QString, QString> &finge() { static QHash<QString, QString> h; return h; }
static QString exe(GAppInfo *a) { return u(g_app_info_get_executable(a)).section('/', -1); }
QVariantList Apps::candidatas(const QString &id) const {
    const Papel *p = papel(id); if (!p) return {}; QVariantList r; QStringList ya;
    if (p->tipos.isEmpty()) { const QString s = finge().value(id, rc().value(p->ayudante)); QHash<QString, QVariantMap> porExe; GList *l = g_app_info_get_all(); for (GList *i = l; i; i = i->next) { auto *a = G_APP_INFO(i->data); if (g_app_info_should_show(a) && !porExe.contains(exe(a))) porExe[exe(a)] = mapa(a); } g_list_free_full(l, g_object_unref);
        for (const Ayudante &a : ayudantes(p->ayudante)) { if (a.id.startsWith("debian-") || ya.contains(a.exe)) continue; ya << a.exe; const QVariantMap m = porExe.value(a.exe.section('/', -1)); r << QVariantMap{{"id", a.id}, {"nombre", m.isEmpty() ? a.nombre : m["nombre"]}, {"icono", m.isEmpty() ? a.icono : m["icono"]}, {"on", a.id == s}}; }
        if (!r.isEmpty() && std::none_of(r.begin(), r.end(), [](const QVariant &v) { return v.toMap()["on"].toBool(); })) { QVariantMap m = r[0].toMap(); m["on"] = true; r[0] = m; } return r; }
    QString s = finge().value(id); if (s.isEmpty()) if (GAppInfo *d = g_app_info_get_default_for_type(p->tipos[0], FALSE)) { s = u(g_app_info_get_id(d)); g_object_unref(d); }
    GList *l = g_app_info_get_all_for_type(p->tipos[0]); for (GList *i = l; i; i = i->next) { auto *a = G_APP_INFO(i->data); QVariantMap m = mapa(a); const QString k = m["id"].toString(); if (k.isEmpty() || ya.contains(k) || (!g_app_info_should_show(a) && k != s) || (id == "web" && u(g_app_info_get_executable(a)).contains("exo-open"))) continue; ya << k; m["on"] = k == s; bool rep = false; for (QVariant &o : r) if (o.toMap()["nombre"] == m["nombre"]) { rep = true; if (k == s) o = m; } if (!rep) r << m; } g_list_free_full(l, g_object_unref); std::sort(r.begin(), r.end(), porNombre); return r;
}
void Apps::releePapeles() { pap.clear(); for (const Papel &p : papeles()) { const QVariantList l = candidatas(p.id); if (l.isEmpty()) continue; QVariantMap m{{"id", p.id}, {"titulo", u(p.nombre)}, {"glifo", p.icono}, {"color", p.color}, {"n", l.size()}, {"app", "Sin elegir"}, {"icono", ""}}; for (const QVariant &v : l) if (v.toMap()["on"].toBool()) { m["app"] = v.toMap()["nombre"]; m["icono"] = v.toMap()["icono"]; } pap << m; } Q_EMIT papelesCambian(); }
static bool guarda(const QString &f, const QByteArray &d) { QDir().mkpath(QFileInfo(f).path()); QSaveFile s(f); return s.open(QIODevice::WriteOnly) && s.write(d) == d.size() && s.commit(); }
void Apps::predetermina(const QString &id, const QString &app) {
    const Papel *p = papel(id); if (!p) return; finge()[id] = app; QString ay = app, orden; // identificador del ayudante de XFCE
    if (!p->tipos.isEmpty()) { GDesktopAppInfo *d = g_desktop_app_info_new(app.toUtf8().constData()); if (!d) return; const QString e = exe(G_APP_INFO(d)), nom = u(g_app_info_get_display_name(G_APP_INFO(d))), ic = icono(G_APP_INFO(d)); orden = u(g_app_info_get_executable(G_APP_INFO(d)));
        escribe("predeterminada de " + id + " = " + app + " (" + QString::number(p->tipos.size()) + " tipos)", [&] { for (const char *t : p->tipos) { GError *er = nullptr; if (!g_app_info_set_as_default_for_type(G_APP_INFO(d), t, &er)) { Nucleo::uno()->avisa("No se pudo cambiar la aplicación", true); g_clear_error(&er); break; } } }); g_object_unref(d);
        if (p->ayudante) { ay.clear(); for (const Ayudante &a : ayudantes(p->ayudante)) if (a.exe.section('/', -1) == e) { ay = a.id; break; } if (ay.isEmpty()) { ay = "custom-" + u(p->ayudante); const QString f = dirsAyudantes()[0] + "/" + ay + ".desktop"; escribe("escribir " + f, [&] { guarda(f, ("[Desktop Entry]\nNoDisplay=true\nVersion=1.0\nEncoding=UTF-8\nType=X-XFCE-Helper\nX-XFCE-Category=" + u(p->ayudante) + "\nX-XFCE-CommandsWithParameter=" + orden + " \"%s\"\nIcon=" + ic + "\nName=" + nom + "\nX-XFCE-Commands=" + orden + "\n").toUtf8()); }); } } }
    if (p->ayudante) escribe("helpers.rc: " + u(p->ayudante) + "=" + ay, [&] { const QString f = cfg() + "/xfce4/helpers.rc"; QFile a(f); QStringList l; if (a.open(QIODevice::ReadOnly)) l = QString::fromUtf8(a.readAll()).split('\n', Qt::SkipEmptyParts); l.removeIf([&](const QString &x) { return x.startsWith(u(p->ayudante) + "="); }); l << u(p->ayudante) + "=" + ay; if (guarda(f, (l.join('\n') + "\n").toUtf8())) rc()[p->ayudante] = ay; else Nucleo::uno()->avisa("No se pudo cambiar la aplicación", true); });
    if (!ensayo()) finge().remove(id); releePapeles();
}

// ---- arranque automatico: el archivo de ~/.config/autostart manda sobre el del sistema
static QHash<QString, bool> &fingeA() { static QHash<QString, bool> h; return h; }
static bool verdad(const QString &s) { return s.compare("true", Qt::CaseInsensitive) == 0; }
void Apps::releeArranque() {
    arr.clear(); const QString mio = cfg() + "/autostart"; QStringList ids; for (const QString &d : {mio, QString("/etc/xdg/autostart")}) for (const QString &f : QDir(d).entryList({"*.desktop"}, QDir::Files)) if (!ids.contains(f)) ids << f;
    static const QStringList sis{"xfce4-notifyd", "xfsettingsd", "xfce-polkit", "polkit-gnome", "xfce4-power-manager", "xfce4-screensaver", "hyperos", "picom", "at-spi-dbus-bus", "xdg-user-dirs", "user-dirs-update-gtk", "nm-applet", "blueman", "teclas-raton", "xapp-sn-watcher"};
    for (const QString &f : std::as_const(ids)) { const bool prop = QFile::exists(mio + "/" + f); const auto m = leeIni((prop ? mio : QString("/etc/xdg/autostart")) + "/" + f), o = leeIni("/etc/xdg/autostart/" + f); const QString solo = m["OnlyShowIn"], no = m["NotShowIn"]; if ((!solo.isEmpty() && !solo.split(';').contains("XFCE")) || no.split(';').contains("XFCE") || (verdad(m["NoDisplay"]) && !prop)) continue;
        const QString t = m["TryExec"]; if (!t.isEmpty() && QStandardPaths::findExecutable(t).isEmpty()) continue; auto loc = [&](const QString &k) { for (const auto &x : {m, o}) for (const QString &s : {k + "[es]", k + "[es_MX]", k + "[es_ES]", k}) if (!x.value(s).isEmpty()) return x.value(s); return QString(); };
        const QString n = loc("Name"); if (n.isEmpty()) continue; arr << QVariantMap{{"id", f}, {"nombre", n}, {"desc", loc("Comment")}, {"icono", m["Icon"].isEmpty() ? o["Icon"] : m["Icon"]}, {"on", fingeA().value(f, !verdad(m["Hidden"]) && m.value("X-GNOME-Autostart-enabled") != "false")}, {"sistema", std::any_of(sis.begin(), sis.end(), [&](const QString &s) { return f.contains(s); })}}; }
    std::sort(arr.begin(), arr.end(), porNombre); Q_EMIT arranqueCambia();
}
void Apps::ponArranque(const QString &id, bool v) {
    if (id.contains('/')) return; const QString mio = cfg() + "/autostart/" + id, org = QFile::exists(mio) ? mio : "/etc/xdg/autostart/" + id; if (ensayo()) fingeA()[id] = v;
    escribe(mio + ": Hidden=" + (v ? "false" : "true"), [&] { QFile a(org); if (!a.open(QIODevice::ReadOnly)) return; QStringList l = QString::fromUtf8(a.readAll()).split('\n'), r; a.close(); bool en = false, puesta = false; const QString h = QString("Hidden=") + (v ? "false" : "true");
        for (const QString &x : l) { if (x.startsWith('[')) { if (en && !puesta) { r << h; puesta = true; } en = x.startsWith("[Desktop Entry]"); } if (en && x.startsWith("Hidden=")) { if (!puesta) r << h; puesta = true; continue; } if (v && en && x.startsWith("X-GNOME-Autostart-enabled=")) continue; r << x; } if (!puesta) { while (!r.isEmpty() && r.last().isEmpty()) r.removeLast(); r << h << QString(); }
        if (!guarda(mio, r.join('\n').toUtf8())) Nucleo::uno()->avisa("No se pudo guardar el cambio", true); }); releeArranque();
}
bool Apps::arranca(const QString &id) const { for (const QVariant &v : arr) if (v.toMap()["id"] == id) return v.toMap()["on"].toBool(); return false; }
void Apps::anadeArranque(const QString &id) {
    for (const QVariant &v : std::as_const(arr)) if (v.toMap()["id"] == id) { ponArranque(id, true); return; } GDesktopAppInfo *d = g_desktop_app_info_new(id.toUtf8().constData()); if (!d) return; const QString f = u(g_desktop_app_info_get_filename(d)), des = cfg() + "/autostart/" + id; if (ensayo()) arr << QVariantMap{{"id", id}, {"nombre", u(g_app_info_get_display_name(G_APP_INFO(d)))}, {"desc", ""}, {"icono", icono(G_APP_INFO(d))}, {"on", true}, {"sistema", false}}; g_object_unref(d);
    escribe("copiar " + f + " a " + des, [&] { QFile a(f); if (a.open(QIODevice::ReadOnly) && guarda(des, a.readAll())) return; Nucleo::uno()->avisa("No se pudo guardar el cambio", true); }); if (ensayo()) Q_EMIT arranqueCambia(); else releeArranque();
}
