#include <gio/gio.h>
#include <gio/gdesktopappinfo.h>
#include "gio.h"
#include <QFile>
#include <QSet>
#include <algorithm>
#include <cstring>
namespace gio {
static const char *BUS = "org.hyperos.Archivos", *OBJ = "/org/hyperos/Archivos";
static QString q(char *s) { const QString r = QString::fromUtf8(s); g_free(s); return r; }
static QString err(GError *e) { const QString r = e ? QString::fromUtf8(e->message) : QString("error desconocido"); if (e) g_error_free(e); return r; }
QString mime(const QString &ruta) {
    GFile *f = g_file_new_for_path(QFile::encodeName(ruta).constData()); GFileInfo *i = g_file_query_info(f, G_FILE_ATTRIBUTE_STANDARD_CONTENT_TYPE, G_FILE_QUERY_INFO_NONE, nullptr, nullptr); QString r = "application/octet-stream";
    if (i) { if (const char *t = g_file_info_get_content_type(i)) r = t; g_object_unref(i); } g_object_unref(f); return r;
}
QVector<App> apps(const QString &ruta, bool todas) {
    QVector<App> v; const QByteArray m = mime(ruta).toUtf8(); GAppInfo *d = g_app_info_get_default_for_type(m.constData(), FALSE); GList *l = todas ? g_app_info_get_all() : g_app_info_get_all_for_type(m.constData()); QSet<QString> ya;
    auto pon = [&](GAppInfo *a, bool def) {
        const QString id = g_app_info_get_id(a); if (id.isEmpty() || ya.contains(id) || !g_app_info_should_show(a)) return; if (todas && !g_app_info_supports_uris(a) && !g_app_info_supports_files(a)) return;
        ya << id; App x; x.id = id; x.nombre = QString::fromUtf8(g_app_info_get_display_name(a)); x.defecto = def; if (GIcon *ic = g_app_info_get_icon(a)) x.icono = q(g_icon_to_string(ic)); v << x; };
    if (d && !todas) pon(d, true);
    for (GList *p = l; p; p = p->next) pon(G_APP_INFO(p->data), false);
    g_list_free_full(l, g_object_unref); if (d) g_object_unref(d);
    if (todas) std::sort(v.begin(), v.end(), [](const App &a, const App &b) { return a.nombre.localeAwareCompare(b.nombre) < 0; });
    return v;
}
static QString lanza(GAppInfo *a, const QStringList &rutas) { GList *l = nullptr; for (const QString &r : rutas) l = g_list_append(l, g_filename_to_uri(QFile::encodeName(r).constData(), nullptr, nullptr)); GError *e = nullptr; const bool ok = g_app_info_launch_uris(a, l, nullptr, &e); g_list_free_full(l, g_free); return ok ? QString() : err(e); }
QString abre(const QString &ruta) { GAppInfo *a = g_app_info_get_default_for_type(mime(ruta).toUtf8().constData(), FALSE); if (!a) return "sin-app"; const QString r = lanza(a, {ruta}); g_object_unref(a); return r; }
QString abreCon(const QString &id, const QStringList &rutas, bool siempre) { GDesktopAppInfo *a = g_desktop_app_info_new(id.toUtf8().constData()); if (!a) return "la aplicación ya no está"; if (siempre && !rutas.isEmpty()) g_app_info_set_as_default_for_type(G_APP_INFO(a), mime(rutas[0]).toUtf8().constData(), nullptr); const QString r = lanza(G_APP_INFO(a), rutas); g_object_unref(a); return r; }

static GVolumeMonitor *mon() { static GVolumeMonitor *m = g_volume_monitor_get(); return m; }
static QString rutaDe(GMount *m) { GFile *f = g_mount_get_root(m); char *p = g_file_get_path(f); const QString r = p ? QFile::decodeName(p) : QString(); g_free(p); g_object_unref(f); return r; }
static QString idDe(GVolume *v) { const QString r = q(g_volume_get_identifier(v, G_VOLUME_IDENTIFIER_KIND_UNIX_DEVICE)); return r.isEmpty() ? q(g_volume_get_name(v)) : r; }
QVector<Vol> volumenes() {
    QVector<Vol> r; GList *l = g_volume_monitor_get_volumes(mon());
    for (GList *p = l; p; p = p->next) {
        GVolume *v = G_VOLUME(p->data); Vol x; x.id = idDe(v); x.nombre = q(g_volume_get_name(v));
        if (GMount *m = g_volume_get_mount(v)) { x.montado = true; x.ruta = rutaDe(m); x.expulsable = g_mount_can_eject(m) || g_mount_can_unmount(m); g_object_unref(m); }
        if (GDrive *d = g_volume_get_drive(v)) { x.usb = g_drive_is_removable(d); g_object_unref(d); } r << x; }
    g_list_free_full(l, g_object_unref); l = g_volume_monitor_get_mounts(mon());
    for (GList *p = l; p; p = p->next) { GMount *m = G_MOUNT(p->data); if (GVolume *v = g_mount_get_volume(m)) { g_object_unref(v); continue; } if (g_mount_is_shadowed(m)) continue; Vol x; x.ruta = rutaDe(m); if (x.ruta.isEmpty()) continue; x.id = "m:" + x.ruta; x.nombre = q(g_mount_get_name(m)); x.montado = true; x.expulsable = g_mount_can_unmount(m); r << x; }
    g_list_free_full(l, g_object_unref); return r;
}
static std::function<void()> avisa; static void cb(GVolumeMonitor *, gpointer, gpointer) { if (avisa) avisa(); }
void alCambiar(std::function<void()> f) { avisa = std::move(f); for (const char *s : {"volume-added", "volume-removed", "volume-changed", "mount-added", "mount-removed", "mount-changed"}) g_signal_connect(mon(), s, G_CALLBACK(cb), nullptr); }
static GVolume *vol(const QString &id) { GVolume *r = nullptr; GList *l = g_volume_monitor_get_volumes(mon()); for (GList *p = l; p; p = p->next) if (!r && idDe(G_VOLUME(p->data)) == id) r = G_VOLUME(g_object_ref(p->data)); g_list_free_full(l, g_object_unref); return r; }
using F2 = std::function<void(QString, QString)>; using F1 = std::function<void(QString)>;
void monta(const QString &id, F2 f) {
    GVolume *v = vol(id); if (!v) { f("el disco ya no está", {}); return; } GMountOperation *op = g_mount_operation_new();
    g_volume_mount(v, G_MOUNT_MOUNT_NONE, op, nullptr, [](GObject *o, GAsyncResult *r, gpointer d) {
        F2 *f = static_cast<F2 *>(d); GError *e = nullptr;
        if (g_volume_mount_finish(G_VOLUME(o), r, &e)) { GMount *m = g_volume_get_mount(G_VOLUME(o)); (*f)({}, m ? rutaDe(m) : QString()); if (m) g_object_unref(m); } else (*f)(err(e), {});
        delete f; }, new F2(f)); g_object_unref(op); g_object_unref(v);
}
void expulsa(const QString &id, F1 f) {
    GMount *m = nullptr;
    if (id.startsWith("m:")) { GList *l = g_volume_monitor_get_mounts(mon()); for (GList *p = l; p; p = p->next) if (!m && rutaDe(G_MOUNT(p->data)) == id.mid(2)) m = G_MOUNT(g_object_ref(p->data)); g_list_free_full(l, g_object_unref); }
    else if (GVolume *v = vol(id)) { m = g_volume_get_mount(v); g_object_unref(v); }
    if (!m) { f("el disco no está montado"); return; } GMountOperation *op = g_mount_operation_new(); // sin forzar: si algo lo usa, avisa
    if (g_mount_can_eject(m)) g_mount_eject_with_operation(m, G_MOUNT_UNMOUNT_NONE, op, nullptr, [](GObject *o, GAsyncResult *r, gpointer d) { F1 *f = static_cast<F1 *>(d); GError *e = nullptr; (*f)(g_mount_eject_with_operation_finish(G_MOUNT(o), r, &e) ? QString() : err(e)); delete f; }, new F1(f));
    else g_mount_unmount_with_operation(m, G_MOUNT_UNMOUNT_NONE, op, nullptr, [](GObject *o, GAsyncResult *r, gpointer d) { F1 *f = static_cast<F1 *>(d); GError *e = nullptr; (*f)(g_mount_unmount_with_operation_finish(G_MOUNT(o), r, &e) ? QString() : err(e)); delete f; }, new F1(f));
    g_object_unref(op); g_object_unref(m);
}
static std::function<void(QStringList)> abreV;
static void llamada(GDBusConnection *, const gchar *, const gchar *, const gchar *, const gchar *met, GVariant *p, GDBusMethodInvocation *inv, gpointer) {
    if (strcmp(met, "Abre")) { // org.freedesktop.FileManager1: «mostrar en carpeta» de los navegadores y demas programas
        QStringList l; GVariantIter *it; const gchar *s, *id; g_variant_get(p, "(as&s)", &it, &id); while (g_variant_iter_next(it, "&s", &s)) { GFile *f = g_file_new_for_uri(s); char *r = g_file_get_path(f); if (r) l << (strcmp(met, "ShowFolders") ? "sel:" : "") + QFile::decodeName(r); g_free(r); g_object_unref(f); }
        g_variant_iter_free(it); g_dbus_method_invocation_return_value(inv, nullptr); if (abreV && !l.isEmpty()) abreV(l.mid(0, 5)); return; }
    QStringList l; GVariantIter *it; const gchar *s; g_variant_get(p, "(as)", &it); while (g_variant_iter_next(it, "&s", &s)) l << QString::fromUtf8(s);
    g_variant_iter_free(it); g_dbus_method_invocation_return_value(inv, nullptr); if (abreV) abreV(l);
}
void sirve(std::function<void(QStringList)> f) {
    abreV = std::move(f); static GDBusNodeInfo *n = g_dbus_node_info_new_for_xml("<node><interface name='org.hyperos.Archivos'><method name='Abre'><arg type='as' direction='in'/></method></interface><interface name='org.freedesktop.FileManager1'>"
        "<method name='ShowFolders'><arg type='as' name='URIs' direction='in'/><arg type='s' name='StartupId' direction='in'/></method><method name='ShowItems'><arg type='as' name='URIs' direction='in'/><arg type='s' name='StartupId' direction='in'/></method>"
        "<method name='ShowItemProperties'><arg type='as' name='URIs' direction='in'/><arg type='s' name='StartupId' direction='in'/></method></interface></node>", nullptr); static const GDBusInterfaceVTable t = {llamada, nullptr, nullptr, {nullptr}};
    g_bus_own_name(G_BUS_TYPE_SESSION, BUS, G_BUS_NAME_OWNER_FLAGS_NONE, [](GDBusConnection *c, const gchar *, gpointer) { g_dbus_connection_register_object(c, OBJ, n->interfaces[0], &t, nullptr, nullptr, nullptr); }, nullptr, nullptr, nullptr, nullptr);
    g_bus_own_name(G_BUS_TYPE_SESSION, "org.freedesktop.FileManager1", GBusNameOwnerFlags(G_BUS_NAME_OWNER_FLAGS_REPLACE | G_BUS_NAME_OWNER_FLAGS_ALLOW_REPLACEMENT), [](GDBusConnection *c, const gchar *, gpointer) { g_dbus_connection_register_object(c, "/org/freedesktop/FileManager1", n->interfaces[1], &t, nullptr, nullptr, nullptr); }, nullptr, nullptr, nullptr, nullptr);
}
bool yaAbierto(const QStringList &rutas) {
    GDBusConnection *c = g_bus_get_sync(G_BUS_TYPE_SESSION, nullptr, nullptr); if (!c) return false; GVariantBuilder b; g_variant_builder_init(&b, G_VARIANT_TYPE("as")); for (const QString &r : rutas) g_variant_builder_add(&b, "s", r.toUtf8().constData());
    GVariant *v = g_dbus_connection_call_sync(c, BUS, OBJ, BUS, "Abre", g_variant_new("(as)", &b), nullptr, G_DBUS_CALL_FLAGS_NO_AUTO_START, 1500, nullptr, nullptr); g_object_unref(c); if (!v) return false; g_variant_unref(v); return true;
}
}
