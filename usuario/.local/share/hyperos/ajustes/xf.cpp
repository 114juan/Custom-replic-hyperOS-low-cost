#include <xfconf/xfconf.h>
#include "xf.h"
#include "nucleo.h"
#include <QHash>
static bool listo() { static const bool l = [] { GError *e = nullptr; const bool ok = xfconf_init(&e); if (e) { qWarning("xfconf: %s", e->message); g_error_free(e); } return ok; }(); return l; }
static XfconfChannel *canalDe(const QString &c) {
    static QHash<QString, XfconfChannel *> h; if (!listo()) return nullptr; if (h.contains(c)) return h[c];
    XfconfChannel *x = xfconf_channel_get(c.toUtf8().constData()); h[c] = x;
    g_signal_connect(x, "property-changed", G_CALLBACK(+[](XfconfChannel *, const gchar *p, const GValue *, gpointer d) { const QString pr = QString::fromUtf8(p); const auto *n = static_cast<QString *>(d); Q_EMIT Xf::uno()->cambio(*n, pr); }), new QString(c));
    return x;
}
static QVariant deG(const GValue *v) {
    if (!v || !G_IS_VALUE(v)) return {};
    if (G_VALUE_HOLDS(v, G_TYPE_PTR_ARRAY)) { QVariantList l; bool textos = true; auto *a = static_cast<GPtrArray *>(g_value_get_boxed(v)); for (guint i = 0; a && i < a->len; i++) { const QVariant x = deG(static_cast<GValue *>(a->pdata[i])); textos = textos && x.typeId() == QMetaType::QString; l << x; } if (!textos) return l; QStringList t; for (const QVariant &x : l) t << x.toString(); return t; }
    if (G_VALUE_HOLDS(v, G_TYPE_STRV)) { QStringList t; for (char **s = static_cast<char **>(g_value_get_boxed(v)); s && *s; s++) t << QString::fromUtf8(*s); return t; }
    switch (G_VALUE_TYPE(v)) {
    case G_TYPE_BOOLEAN: return bool(g_value_get_boolean(v)); case G_TYPE_INT: return g_value_get_int(v); case G_TYPE_UINT: return g_value_get_uint(v); case G_TYPE_DOUBLE: return g_value_get_double(v); case G_TYPE_FLOAT: return double(g_value_get_float(v));
    case G_TYPE_STRING: return QString::fromUtf8(g_value_get_string(v)); case G_TYPE_INT64: return qlonglong(g_value_get_int64(v)); case G_TYPE_UINT64: return qulonglong(g_value_get_uint64(v)); default: return {};
    }
}
static QHash<QString, QVariant> &finge() { static QHash<QString, QVariant> h; return h; }   // solo en ensayo; valor invalido = quitada
// Prueba de verdad contra un xfconfd aislado: HYPER_XFCONF=1 junto al ensayo, y solo si el bus no es el de una sesion de usuario
static void escribeX(const QString &q, const std::function<void()> &f) { static const bool aparte = ensayo() && qEnvironmentVariableIsSet("HYPER_XFCONF") && !qEnvironmentVariableIsEmpty("DBUS_SESSION_BUS_ADDRESS") && !qgetenv("DBUS_SESSION_BUS_ADDRESS").contains("/run/user/"); if (aparte) { anota(q + "  [xfconfd aislado]"); f(); } else escribe(q, f); }
Xf *Xf::uno() { static auto *x = new Xf; return x; }
QVariant Xf::lee(const QString &c, const QString &p, const QVariant &def) {
    if (ensayo()) { const auto i = finge().constFind(c + p); if (i != finge().constEnd()) return i->isValid() ? *i : def; }
    XfconfChannel *x = canalDe(c); if (!x) return def; GValue g = G_VALUE_INIT; if (!xfconf_channel_get_property(x, p.toUtf8().constData(), &g)) return def; const QVariant v = deG(&g); g_value_unset(&g); return v.isValid() ? v : def;
}
static QString comoTexto(const QVariant &v) { return v.typeId() == QMetaType::QStringList || v.typeId() == QMetaType::QVariantList ? "[" + v.toStringList().join(", ") + "]" : v.toString(); }
void Xf::pon(const QString &c, const QString &p, const QVariant &v0, const QString &tipo) {
    QVariant v = v0; if (tipo == "bool") v = v.toBool(); else if (tipo == "int") v = qRound(v.toDouble()); else if (tipo == "uint") v = uint(qMax(0, qRound(v.toDouble()))); else if (tipo == "double") v = v.toDouble(); else if (tipo == "lista") v = v.toStringList(); else v = v.toString();
    if (ensayo()) finge()[c + p] = v;
    escribeX("xfconf " + c + " " + p + " = " + comoTexto(v) + " (" + tipo + ")", [&] {
        XfconfChannel *x = canalDe(c); if (!x) { Nucleo::uno()->avisa("No responde la configuración de XFCE", true); return; } const QByteArray q = p.toUtf8(); gboolean ok = FALSE;
        if (tipo == "bool") ok = xfconf_channel_set_bool(x, q.constData(), v.toBool()); else if (tipo == "int") ok = xfconf_channel_set_int(x, q.constData(), v.toInt()); else if (tipo == "uint") ok = xfconf_channel_set_uint(x, q.constData(), v.toUInt()); else if (tipo == "double") ok = xfconf_channel_set_double(x, q.constData(), v.toDouble());
        else if (tipo == "lista") { const QStringList l = v.toStringList(); QList<QByteArray> b; QList<const char *> s; for (const QString &t : l) b << t.toUtf8(); for (const QByteArray &t : b) s << t.constData(); s << nullptr; if (l.isEmpty()) { xfconf_channel_reset_property(x, q.constData(), FALSE); ok = TRUE; } else ok = xfconf_channel_set_string_list(x, q.constData(), s.constData()); }
        else ok = xfconf_channel_set_string(x, q.constData(), v.toString().toUtf8().constData());
        if (!ok) Nucleo::uno()->avisa("No se pudo guardar el cambio", true); });
    Q_EMIT cambio(c, p);
}
void Xf::quita(const QString &c, const QString &p) {
    if (ensayo()) { finge()[c + p] = QVariant(); for (auto i = finge().begin(); i != finge().end(); ++i) if (i.key().startsWith(c + p + "/")) *i = QVariant(); }
    escribeX("xfconf " + c + " quitar " + p, [&] { if (XfconfChannel *x = canalDe(c)) xfconf_channel_reset_property(x, p.toUtf8().constData(), TRUE); }); Q_EMIT cambio(c, p);
}
QVariantMap Xf::todas(const QString &c, const QString &base) {
    QVariantMap m; if (XfconfChannel *x = canalDe(c)) if (GHashTable *h = xfconf_channel_get_properties(x, base.isEmpty() ? nullptr : base.toUtf8().constData())) { GHashTableIter i; gpointer k, v; g_hash_table_iter_init(&i, h); while (g_hash_table_iter_next(&i, &k, &v)) { const QVariant q = deG(static_cast<GValue *>(v)); if (q.isValid()) m.insert(QString::fromUtf8(static_cast<char *>(k)), q); } g_hash_table_destroy(h); }
    if (ensayo()) for (auto i = finge().constBegin(); i != finge().constEnd(); ++i) if (i.key().startsWith(c + "/") && i.key().mid(c.size()).startsWith(base)) { if (i->isValid()) m[i.key().mid(c.size())] = *i; else m.remove(i.key().mid(c.size())); }
    return m;
}
void Ajuste::relee() { const QVariant v = Xf::uno()->lee(canal, prop, def); if (v != val) { val = v; Q_EMIT valorCambia(); } }
void Ajuste::componentComplete() { relee(); connect(Xf::uno(), &Xf::cambio, this, [this](const QString &c, const QString &p) { if (c == canal && p == prop) relee(); }); }
void Ajuste::pon(const QVariant &v) { if (v == val) return; Xf::uno()->pon(canal, prop, v, tipo); }
