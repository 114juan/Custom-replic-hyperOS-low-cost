#include "fundido.h"
#include "bus.h"
#include "sistema.h"
#include "nucleo.h"
#include "xf.h"
#include <QCollator>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QTimer>
#include <QFileInfo>
#include <QLocale>
#include <QStandardPaths>
#include <QTimeZone>
#include <algorithm>
#include <libintl.h>
#include <sys/statvfs.h>
#include <sys/utsname.h>
static const char *TD = "org.freedesktop.timedate1", *TO = "/org/freedesktop/timedate1";
Sistema *Sistema::uno() { static auto *s = new Sistema; return s; }
Sistema::Sistema() {
    releeCorriente(); if (!simula()) bus::escucha(bus::sistema(), "org.freedesktop.UPower", "org.freedesktop.DBus.Properties", "PropertiesChanged", "/org/freedesktop/UPower", [this](const QString &, const QString &, const QString &, GVariant *) { releeCorriente(); });
    auto *t = new QTimer(this); t->setSingleShot(true); t->setInterval(60); connect(t, &QTimer::timeout, this, &Sistema::fondoCambia);   // un fondo son decenas de propiedades: se avisa una vez
    connect(Xf::uno(), &Xf::cambio, t, [t](const QString &c, const QString &p) { if (c == "xfce4-desktop" && (p.endsWith("/last-image") || p.endsWith("/image-style"))) t->start(); });
}
static QString lee(const QString &f) { QFile a(f); return a.open(QIODevice::ReadOnly) ? QString::fromUtf8(a.readAll()).trimmed() : QString(); }
static QString tam(double b) { const char *u[] = {"B", "KB", "MB", "GB", "TB"}; int i = 0; while (b >= 1024 && i < 4) { b /= 1024; i++; } QString s = QString::number(b, 'f', b < 10 && i > 2 ? 1 : 0); return s.replace('.', ',') + " " + u[i]; }
static QString grafica() { // nombre de pci.ids a partir de los numeros del dispositivo
    for (const QString &c : QDir("/sys/class/drm").entryList({"card?"}, QDir::Dirs)) { const QString d = "/sys/class/drm/" + c + "/device/", v = lee(d + "vendor").mid(2), p = lee(d + "device").mid(2); if (v.isEmpty()) continue; QFile f("/usr/share/hwdata/pci.ids"); if (!f.open(QIODevice::ReadOnly)) return {}; bool en = false; while (!f.atEnd()) { const QByteArray l = f.readLine(); if (l.isEmpty() || l[0] == '#') continue; if (l[0] != '\t') { if (en) break; en = l.startsWith(v.toUtf8() + "  "); continue; } if (en && l[1] != '\t' && l.mid(1).startsWith(p.toUtf8() + "  ")) { QString n = QString::fromUtf8(l.mid(7)).trimmed(); const qsizetype a = n.indexOf('['), b = n.indexOf(']'); if (a >= 0 && b > a) n = n.mid(a + 1, b - a - 1); return (v == "8086" ? "Intel " : v == "1002" ? "AMD " : v == "10de" ? "NVIDIA " : "") + n; } } } return {};
}
QVariantMap Sistema::equipo() const {
    QVariantMap m; utsname u{}; uname(&u); m["nucleo"] = QString::fromUtf8(u.release); m["arquitectura"] = QString::fromUtf8(u.machine); m["nombre"] = simula() ? QString("pc-de-prueba") : QString::fromUtf8(u.nodename); int n = 0; QString cpu; for (const QString &l : lee("/proc/cpuinfo").split('\n')) { if (l.startsWith("model name") && cpu.isEmpty()) cpu = l.section(':', 1).trimmed(); if (l.startsWith("processor")) n++; }
    cpu.remove("(R)").remove("(TM)").remove(" CPU"); m["procesador"] = cpu.simplified(); m["nucleos"] = n; for (const QString &l : lee("/etc/os-release").split('\n')) if (l.startsWith("PRETTY_NAME=")) m["sistema"] = l.section('=', 1).remove('"'); m["escritorio"] = "XFCE 4.20"; const QString v = lee("/usr/share/xfce4/panel/version"); if (!v.isEmpty()) m["escritorio"] = "XFCE " + v; m["grafica"] = grafica();
    const QString mk = lee("/sys/class/dmi/id/sys_vendor"), md = lee("/sys/class/dmi/id/product_name"); m["modelo"] = simula() ? QString("Portátil de ejemplo") : (md.startsWith(mk.section(' ', 0, 0), Qt::CaseInsensitive) ? md : mk + " " + md).simplified(); return m;
}
QVariantMap Sistema::uso() const {
    QVariantMap m; double t = 0, d = 0; for (const QString &l : lee("/proc/meminfo").split('\n')) { if (l.startsWith("MemTotal:")) t = l.section(':', 1).trimmed().section(' ', 0, 0).toDouble() * 1024; if (l.startsWith("MemAvailable:")) d = l.section(':', 1).trimmed().section(' ', 0, 0).toDouble() * 1024; }
    m["memoria"] = tam(t); m["memoriaUsada"] = tam(t - d); m["memoriaParte"] = t > 0 ? (t - d) / t : 0; struct statvfs s{}; if (!statvfs(QFile::encodeName(QDir::homePath()).constData(), &s)) { const double T = double(s.f_blocks) * s.f_frsize, L = double(s.f_bavail) * s.f_frsize; m["disco"] = tam(T); m["discoUsado"] = tam(T - L); m["discoLibre"] = tam(L); m["discoParte"] = T > 0 ? (T - L) / T : 0; }
    const qint64 e = qint64(lee("/proc/uptime").section(' ', 0, 0).toDouble()); const qint64 di = e / 86400, h = e % 86400 / 3600, mi = e % 3600 / 60; QStringList p; if (di) p << QString::number(di) + (di == 1 ? " día" : " días"); if (h) p << QString::number(h) + " h"; p << QString::number(mi) + " min"; m["encendido"] = p.join(" "); return m;
}
QVariantList Sistema::idioma() const { // [titulo, valor], solo para mostrar
    auto n = [](const char *v) { QString s = qEnvironmentVariable("LC_ALL"); if (s.isEmpty()) s = qEnvironmentVariable(v); if (s.isEmpty()) s = qEnvironmentVariable("LANG"); const QLocale l(s.section('.', 0, 0)); if (l.language() == QLocale::C) return QString("Predeterminado"); QString r = l.nativeLanguageName(); if (!r.isEmpty()) r[0] = r[0].toUpper(); const QString t = l.nativeTerritoryName(); return r.contains(t) ? r : r.section(" de ", 0, 0) + " (" + t + ")"; };
    const QLocale f(qEnvironmentVariable("LC_TIME", qEnvironmentVariable("LANG")).section('.', 0, 0)), m(qEnvironmentVariable("LC_MONETARY", qEnvironmentVariable("LANG")).section('.', 0, 0)); return {QStringList{"Idioma del sistema", n("LANG")}, QStringList{"Formato de fechas", f.toString(QDate::currentDate(), QLocale::ShortFormat)}, QStringList{"Moneda", m.currencySymbol(QLocale::CurrencyIsoCode)}};
}
// ---- fecha y hora
void Sistema::releeHora() {
    if (simula()) { static bool ya = false; if (!ya) { ya = true; ntp = true; if (zon.isEmpty()) zon = "America/Lima"; } Q_EMIT horaCambia(); return; }
    bus::llama(bus::sistema(), TD, TO, "org.freedesktop.DBus.Properties", "GetAll", g_variant_new("(s)", TD), [this](GVariant *r, const bus::Fallo &f) { if (f) { zon = QString::fromUtf8(QTimeZone::systemTimeZoneId()); can = false; } else { GVariant *c = g_variant_get_child_value(r, 0); const QVariantMap m = bus::qv(c).toMap(); g_variant_unref(c); zon = m["Timezone"].toString(); ntp = m["NTP"].toBool(); can = m["CanNTP"].toBool(); } Q_EMIT horaCambia(); });
}
static void pide(Sistema *s, const char *met, GVariant *a) { bus::llama(bus::sistema(), TD, TO, TD, met, a, [s](GVariant *, const bus::Fallo &f) { if (f && !f.nombre.contains("InteractiveAuthorizationRequired") && !f.nombre.contains("AccessDenied")) Nucleo::uno()->avisa("No se pudo cambiar la fecha y hora", true); s->releeHora(); }, 120000, true); }   // polkit pregunta la clave
void Sistema::ponHoraAuto(bool v) { ntp = v; Q_EMIT horaCambia(); escribe(QString("timedate1: hora automática ") + (v ? "sí" : "no"), [&] { pide(this, "SetNTP", g_variant_new("(bb)", v, TRUE)); }); }
void Sistema::ponZona(const QString &z) { if (ensayo()) { zon = z; Q_EMIT horaCambia(); } escribe("timedate1: zona " + z, [&] { pide(this, "SetTimezone", g_variant_new("(sb)", z.toUtf8().constData(), TRUE)); }); }
void Sistema::ponHora(int a, int me, int d, int h, int mi) { const QDateTime t(QDate(a, me, d), QTime(h, mi)); if (!t.isValid()) { Nucleo::uno()->avisa("Esa fecha no existe", true); return; } escribe("timedate1: hora " + t.toString("yyyy-MM-dd HH:mm"), [&] { pide(this, "SetTime", g_variant_new("(xbb)", gint64(t.toMSecsSinceEpoch() * 1000), FALSE, TRUE)); }); }
QString Sistema::zonaLegible(const QString &z) const {
    static const QHash<QString, QString> c{{"America", "América"}, {"Europe", "Europa"}, {"Africa", "África"}, {"Asia", "Asia"}, {"Australia", "Australia"}, {"Atlantic", "Atlántico"}, {"Pacific", "Pacífico"}, {"Indian", "Índico"}, {"Antarctica", "Antártida"}, {"Arctic", "Ártico"}}; if (!z.contains('/')) return z; const QString a = z.section('/', 0, 0), b = z.section('/', -1).replace('_', ' ');
    static const QHash<QString, QString> n{{"Bogota", "Bogotá"}, {"Mexico City", "Ciudad de México"}, {"Panama", "Panamá"}, {"Asuncion", "Asunción"}, {"Sao Paulo", "São Paulo"}, {"New York", "Nueva York"}, {"Los Angeles", "Los Ángeles"}, {"London", "Londres"}, {"Paris", "París"}, {"Rome", "Roma"}, {"Berlin", "Berlín"}, {"Moscow", "Moscú"}, {"Tokyo", "Tokio"}, {"Cordoba", "Córdoba"}, {"Havana", "La Habana"}, {"Lisbon", "Lisboa"}, {"Brussels", "Bruselas"}, {"Athens", "Atenas"}, {"Vienna", "Viena"}, {"Warsaw", "Varsovia"}, {"Merida", "Mérida"}, {"Cancun", "Cancún"}}; return n.value(b, b) + ", " + c.value(a, a);
}
QVariantList Sistema::zonas(const QString &busca) const {
    static const QVariantList todas = [this] { QVariantList l; const QDateTime a = QDateTime::currentDateTime(); QList<QByteArray> ids; QFile f("/usr/share/zoneinfo/zone.tab"); if (f.open(QIODevice::ReadOnly)) while (!f.atEnd()) { const QByteArray r = f.readLine().trimmed(); const auto c = r.split('\t'); if (!r.startsWith('#') && c.size() > 2 && !ids.contains(c[2])) ids << c[2]; } if (ids.isEmpty()) ids = QTimeZone::availableTimeZoneIds();   // zone.tab trae una por ciudad, sin los nombres antiguos repetidos
        for (const QByteArray &z : std::as_const(ids)) { const QString s = QString::fromUtf8(z); if (!s.contains('/') || s.startsWith("Etc/")) continue; const int o = QTimeZone(z).offsetFromUtc(a) / 60; const QString n = zonaLegible(s); l << QVariantMap{{"id", s}, {"nombre", n}, {"dif", QString("UTC%1%2%3").arg(o < 0 ? "−" : "+").arg(qAbs(o) / 60).arg(o % 60 ? ":" + QString("%1").arg(qAbs(o) % 60, 2, 10, QChar('0')) : "")}, {"b", ::llano(n + " " + s)}}; }
        QCollator c; std::sort(l.begin(), l.end(), [&](const QVariant &x, const QVariant &y) { return c.compare(x.toMap()["nombre"].toString(), y.toMap()["nombre"].toString()) < 0; }); return l; }();
    if (busca.trimmed().isEmpty()) return todas; const QString b = ::llano(busca.trimmed()); QVariantList r; for (const QVariant &v : todas) if (v.toMap()["b"].toString().contains(b)) r << v; return r;
}
// ---- corriente: solo si esta enchufado. El porcentaje de este equipo es falso y no se lee
void Sistema::releeCorriente() { bool hay = false, on = false; for (const QString &d : QDir("/sys/class/power_supply").entryList(QDir::Dirs | QDir::NoDotAndDotDot)) { const QString b = "/sys/class/power_supply/" + d; if (lee(b + "/type") == "Mains") { hay = true; on = on || lee(b + "/online") == "1"; } } enc = on || !hay; Q_EMIT corrienteCambia(); }
// ---- fondos
QStringList Sistema::monitores() const { // todos los sitios donde xfdesktop guarda un fondo
    QStringList l; const QVariantMap m = Xf::uno()->todas("xfce4-desktop", "/backdrop/screen0"); for (auto i = m.constBegin(); i != m.constEnd(); ++i) { const QString b = i.key().section('/', 0, 4); if (b.count('/') == 4 && b.section('/', 4).startsWith("workspace") && !l.contains(b)) l << b; } if (l.isEmpty()) l << "/backdrop/screen0/monitoreDP-1/workspace0"; return l; }
static QString principal(const QStringList &l) { for (const QString &b : l) if (b.contains("monitoreDP") && b.endsWith("workspace0")) return b; return l[0]; }
QString Sistema::fondo() const { const QString b = principal(monitores()); if (Xf::uno()->lee("xfce4-desktop", b + "/image-style", 5).toInt() == 0) return {}; return Xf::uno()->lee("xfce4-desktop", b + "/last-image").toString(); }
int Sistema::ajusteFondo() const { return Xf::uno()->lee("xfce4-desktop", principal(monitores()) + "/image-style", 5).toInt(); }
static void ponSi(const QVariantMap &hoy, const QString &p, const QVariant &v, const QString &tipo) { if (hoy.value(p) != v) Xf::uno()->pon("xfce4-desktop", p, v, tipo); }   // solo lo que cambia
void Sistema::ponFondo(const QString &r) { conFundido([this, r] { const QVariantMap m = Xf::uno()->todas("xfce4-desktop", "/backdrop/screen0"); for (const QString &b : monitores()) { const QString e = b + "/image-style"; if (r.isEmpty()) { ponSi(m, e, 0, "int"); continue; } ponSi(m, b + "/last-image", r, "string"); if (m.value(e, 5).toInt() == 0) ponSi(m, e, 5, "int"); } }); }
void Sistema::ponAjusteFondo(int x) { conFundido([this, x] { const QVariantMap m = Xf::uno()->todas("xfce4-desktop", "/backdrop/screen0"); for (const QString &b : monitores()) ponSi(m, b + "/image-style", x, "int"); }); }
void Sistema::releeFondos() { // [{titulo, fotos}] por carpeta
    fon.clear(); const QStringList ex{"*.jpg", "*.jpeg", "*.png", "*.bmp", "*.svg"}; const QString im = QStandardPaths::writableLocation(QStandardPaths::PicturesLocation); QStringList dirs; auto baja = [&](const QString &d) { if (!QFileInfo(d).isDir()) return; dirs << d; for (const QString &s : QDir(d).entryList(QDir::Dirs | QDir::NoDotAndDotDot)) dirs << d + "/" + s; };
    if (im != QDir::homePath()) baja(im); for (const char *d : {"/usr/share/backgrounds", "/usr/share/endeavouros/backgrounds", "/usr/share/wallpapers"}) baja(d); QStringList ya;
    for (const QString &d : std::as_const(dirs)) { const QString c = QFileInfo(d).canonicalFilePath(); if (ya.contains(c)) continue; ya << c; QStringList f; for (const QFileInfo &i : QDir(d).entryInfoList(ex, QDir::Files | QDir::Readable, QDir::Time)) { if (i.size() > 60000000) continue; f << i.filePath(); if (f.size() == 60) break; } if (f.isEmpty()) continue; const QString n = QFileInfo(d).fileName(); fon << QVariantMap{{"titulo", d == im ? "Mis imágenes" : d.startsWith("/usr") ? (d.contains("endeavouros") ? "EndeavourOS" : n == "xfce" ? "XFCE" : n == "backgrounds" ? "Del sistema" : n) : n}, {"fotos", f}}; } Q_EMIT fondosCambian();
}
