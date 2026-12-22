#include "bus.h"
#include <QStringList>
namespace bus {
GDBusConnection *sistema() { static GDBusConnection *c = [] { GDBusConnection *x = g_bus_get_sync(G_BUS_TYPE_SYSTEM, nullptr, nullptr); if (x) g_dbus_connection_set_exit_on_close(x, FALSE); return x; }(); return c; }
GDBusConnection *sesion() { static GDBusConnection *c = [] { GDBusConnection *x = g_bus_get_sync(G_BUS_TYPE_SESSION, nullptr, nullptr); if (x) g_dbus_connection_set_exit_on_close(x, FALSE); return x; }(); return c; }
void llama(GDBusConnection *c, const char *quien, const QString &obj, const char *inter, const char *met, GVariant *args, Fin fin, int ms, bool permiso) {
    if (!c) { if (args) g_variant_unref(g_variant_ref_sink(args)); if (fin) fin(nullptr, {"sin-bus", "no hay conexión con el sistema"}); return; }
    g_dbus_connection_call(c, quien, obj.toUtf8().constData(), inter, met, args, nullptr, GDBusCallFlags(permiso ? G_DBUS_CALL_FLAGS_ALLOW_INTERACTIVE_AUTHORIZATION : G_DBUS_CALL_FLAGS_NONE), ms, nullptr,
        [](GObject *o, GAsyncResult *r, gpointer d) { auto *f = static_cast<Fin *>(d); GError *e = nullptr; GVariant *v = g_dbus_connection_call_finish(G_DBUS_CONNECTION(o), r, &e); Fallo x;
            if (e) { char *n = g_dbus_error_get_remote_error(e); x.nombre = n ? QString::fromUtf8(n) : QString("local"); g_free(n); g_dbus_error_strip_remote_error(e); x.texto = QString::fromUtf8(e->message); g_error_free(e); }
            if (*f) (*f)(v, x); if (v) g_variant_unref(v); delete f; }, new Fin(std::move(fin)));
}
void pon(GDBusConnection *c, const char *quien, const QString &obj, const char *inter, const char *prop, GVariant *v, Fin fin) { llama(c, quien, obj, "org.freedesktop.DBus.Properties", "Set", g_variant_new("(ssv)", inter, prop, v), std::move(fin)); }
guint escucha(GDBusConnection *c, const char *quien, const char *inter, const char *nom, const char *obj, Senal f) {
    if (!c) return 0;
    return g_dbus_connection_signal_subscribe(c, quien, inter, nom, obj, nullptr, G_DBUS_SIGNAL_FLAGS_NONE,
        [](GDBusConnection *, const gchar *, const gchar *o, const gchar *i, const gchar *n, GVariant *p, gpointer d) { (*static_cast<Senal *>(d))(QString::fromUtf8(o), QString::fromUtf8(i), QString::fromUtf8(n), p); },
        new Senal(std::move(f)), [](gpointer d) { delete static_cast<Senal *>(d); });
}
void calla(GDBusConnection *c, guint &id) { if (c && id) g_dbus_connection_signal_unsubscribe(c, id); id = 0; }
QVariant qv(GVariant *v) {
    if (!v) return {};
    switch (g_variant_classify(v)) {
    case G_VARIANT_CLASS_BOOLEAN: return bool(g_variant_get_boolean(v)); case G_VARIANT_CLASS_BYTE: return int(g_variant_get_byte(v)); case G_VARIANT_CLASS_INT16: return int(g_variant_get_int16(v)); case G_VARIANT_CLASS_UINT16: return int(g_variant_get_uint16(v));
    case G_VARIANT_CLASS_INT32: return int(g_variant_get_int32(v)); case G_VARIANT_CLASS_UINT32: return uint(g_variant_get_uint32(v)); case G_VARIANT_CLASS_INT64: return qlonglong(g_variant_get_int64(v)); case G_VARIANT_CLASS_UINT64: return qulonglong(g_variant_get_uint64(v));
    case G_VARIANT_CLASS_DOUBLE: return g_variant_get_double(v); case G_VARIANT_CLASS_STRING: case G_VARIANT_CLASS_OBJECT_PATH: case G_VARIANT_CLASS_SIGNATURE: return QString::fromUtf8(g_variant_get_string(v, nullptr));
    case G_VARIANT_CLASS_VARIANT: { GVariant *x = g_variant_get_variant(v); const QVariant r = qv(x); g_variant_unref(x); return r; }
    default: break;
    }
    const gsize n = g_variant_n_children(v);
    if (g_variant_is_of_type(v, G_VARIANT_TYPE_BYTESTRING)) { gsize k = 0; const auto *b = static_cast<const char *>(g_variant_get_fixed_array(v, &k, 1)); return QByteArray(b, qsizetype(k)); }
    if (g_variant_is_of_type(v, G_VARIANT_TYPE("a{?*}"))) { QVariantMap m; for (gsize i = 0; i < n; i++) { GVariant *e = g_variant_get_child_value(v, i), *k = g_variant_get_child_value(e, 0), *x = g_variant_get_child_value(e, 1); m.insert(qv(k).toString(), qv(x)); g_variant_unref(k); g_variant_unref(x); g_variant_unref(e); } return m; }
    const bool textos = g_variant_is_of_type(v, G_VARIANT_TYPE("as")) || g_variant_is_of_type(v, G_VARIANT_TYPE("ao")); QStringList t; QVariantList l;
    for (gsize i = 0; i < n; i++) { GVariant *e = g_variant_get_child_value(v, i); if (textos) t << QString::fromUtf8(g_variant_get_string(e, nullptr)); else l << qv(e); g_variant_unref(e); }
    return textos ? QVariant(t) : QVariant(l);
}
bool esta(GDBusConnection *c, const char *quien) {
    if (!c) return false; GVariant *v = g_dbus_connection_call_sync(c, "org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus", "NameHasOwner", g_variant_new("(s)", quien), nullptr, G_DBUS_CALL_FLAGS_NONE, 800, nullptr, nullptr);
    gboolean b = FALSE; if (v) { g_variant_get(v, "(b)", &b); g_variant_unref(v); } return b;
}
}
