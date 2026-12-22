#include "bus.h"
#include "bt.h"
#include <QDir>
#include "nucleo.h"
#include <algorithm>
#include <cstring>
static const char *BZ = "org.bluez", *AG = "/org/hyperos/Ajustes/agente";
Bt *Bt::uno() { static auto *b = new Bt; return b; }
Bt::Bt() { pronto.setSingleShot(true); pronto.setInterval(200); connect(&pronto, &QTimer::timeout, this, &Bt::lee); connect(Nucleo::uno(), &Nucleo::visibleCambia, this, [this] { base(Nucleo::uno()->visible()); }); base(Nucleo::uno()->visible()); }
void Bt::base(bool v) {
    if (simula()) { if (v) inventa(); return; }
    if (v && !sen) { sen = bus::escucha(bus::sistema(), BZ, nullptr, nullptr, nullptr, [this](const QString &, const QString &, const QString &n, GVariant *d) { const char *i = ""; if (n == "PropertiesChanged") g_variant_get_child(d, 0, "&s", &i); if (!strncmp(i, "org.bluez.Media", 15)) return; if (!pronto.isActive()) pronto.start(); }); lee(); }
    else if (!v) { bus::calla(bus::sistema(), sen); pronto.stop(); }
}
void Bt::mira(bool p) { pagina = p; if (simula()) { if (p) inventa(); busca_(p); return; } if (p) { agente(true); lee(); if (on) busca_(true); } else { busca_(false); if (inv) responde(false); agente(false); } }
void Bt::busca_(bool v) {
    static auto *basta = [this] { auto *t = new QTimer(this); t->setSingleShot(true); t->setInterval(30000); connect(t, &QTimer::timeout, this, [this] { busca_(false); }); return t; }(); if (v) basta->start(); else basta->stop();   // buscar gasta: medio minuto cada vez
    if (simula()) { busca = v && on; Q_EMIT cambia(); return; } if (ad.isEmpty() || v == buscoYo) return; if (v && !on) return;
    escribe(QString("BlueZ: ") + (v ? "empezar" : "dejar") + " de buscar", [&] { buscoYo = v; bus::llama(bus::sistema(), BZ, ad, "org.bluez.Adapter1", v ? "StartDiscovery" : "StopDiscovery", nullptr, [this, v](GVariant *, const bus::Fallo &f) { if (f && v) buscoYo = false; pronto.start(); }); });
}
void Bt::lee() {
    if (leyendo) { otra = true; return; } leyendo = true;
    bus::llama(bus::sistema(), BZ, "/", "org.freedesktop.DBus.ObjectManager", "GetManagedObjects", nullptr, [this](GVariant *r, const bus::Fallo &f) { leyendo = false; if (f) obj.clear(); else { GVariant *m = g_variant_get_child_value(r, 0); obj = bus::qv(m).toMap(); g_variant_unref(m); } monta(); if (otra) { otra = false; pronto.start(); } });
}
static QString icono(const QVariantMap &d) { const QString i = d["Icon"].toString(); if (i.startsWith("audio-head")) return "headphones"; if (i.startsWith("audio")) return "speaker"; if (i == "input-keyboard") return "keyboard"; if (i == "input-mouse") return "mouse"; if (i == "input-gaming") return "sports_esports"; if (i == "input-tablet") return "stylus"; if (i == "phone") return "smartphone"; if (i == "computer") return "computer"; if (i.startsWith("printer")) return "print"; if (i.startsWith("camera")) return "photo_camera"; if (i.startsWith("video")) return "tv"; return "bluetooth"; }
void Bt::monta() {
    ad.clear(); QVariantMap a; for (auto i = obj.constBegin(); i != obj.constEnd(); ++i) if (i->toMap().contains("org.bluez.Adapter1")) { ad = i.key(); a = i->toMap()["org.bluez.Adapter1"].toMap(); break; }
    const bool antes = on, habia = hayA; hayA = !ad.isEmpty(); para = !hayA && !QDir("/sys/class/bluetooth").entryList(QDir::Dirs | QDir::NoDotAndDotDot).isEmpty();   // hay adaptador pero BlueZ no corre
    if (hayA && !habia && pagina) { agente(false); agente(true); } if (hayA && quiere) { quiere = false; if (!a["Powered"].toBool()) enciende(true); }
    on = a["Powered"].toBool(); nom = a["Alias"].toString(); vis = a["Discoverable"].toBool(); busca = a["Discovering"].toBool(); QVariantList c, g, d;
    if (on) for (auto i = obj.constBegin(); i != obj.constEnd(); ++i) { const QVariantMap o = i->toMap(), v = o["org.bluez.Device1"].toMap(); if (v.isEmpty() || v["Adapter"].toString() != ad) continue; const bool k = v["Connected"].toBool(), p = v["Paired"].toBool() || v["Bonded"].toBool(); if (!k && !p && (v["Name"].toString().isEmpty() || !v.contains("RSSI"))) continue;   // sin nombre no dice nada
        const QVariant ba = o["org.bluez.Battery1"].toMap()["Percentage"]; const QString t = tarea[i.key()].toString(); QVariantMap x{{"ruta", i.key()}, {"nombre", v["Alias"]}, {"icono", icono(v)}, {"on", k}, {"guardado", p}, {"fuerza", v.contains("RSSI") ? v["RSSI"].toInt() : -999}, {"ocupado", !t.isEmpty()}, {"estado", !t.isEmpty() ? t : k ? (ba.isValid() ? "Conectado | Batería " + ba.toString() + " %" : QString("Conectado")) : p ? "Guardado" : ""}}; (k ? c : p ? g : d) << x; }
    std::stable_sort(d.begin(), d.end(), [](const QVariant &x, const QVariant &y) { return x.toMap()["nombre"].toString().localeAwareCompare(y.toMap()["nombre"].toString()) < 0; }); con = c; gua = g; dis = d; listo = true; if (pagina && on && !antes) busca_(true); if (!on) buscoYo = false; Q_EMIT cambia();
}
static QString motivo(const bus::Fallo &f) { const QString n = f.nombre; return n.contains("AuthenticationFailed") || n.contains("AuthenticationRejected") ? "El código no coincide o fue rechazado" : n.contains("AuthenticationTimeout") ? "El otro dispositivo no respondió a tiempo" : n.contains("AuthenticationCanceled") ? "Emparejamiento cancelado" : n.contains("NotReady") || n.contains("Blocked") ? "El Bluetooth está bloqueado o apagado" : "No se pudo conectar. Comprueba que esté encendido y cerca"; }
QString Bt::nombreDe(const QString &r) const { if (simula()) { for (const QVariantList *l : {&con, &gua, &dis}) for (const QVariant &v : *l) if (v.toMap()["ruta"] == r) return v.toMap()["nombre"].toString(); return {}; } return obj[r].toMap()["org.bluez.Device1"].toMap()["Alias"].toString(); }
void Bt::ocupado(const QString &r, const QString &t) { if (t.isEmpty()) tarea.remove(r); else tarea[r] = t; if (!simula()) monta(); }
static QVariantMap *halla(QVariantList &l, const QString &r) { for (QVariant &v : l) if (v.toMap()["ruta"] == r) return static_cast<QVariantMap *>(v.data()); return nullptr; }
void Bt::enciende(bool v) {
    if (simula()) { anota(QString("BlueZ: Bluetooth ") + (v ? "encendido" : "apagado")); on = v; busca = v && pagina; Q_EMIT cambia(); return; }
    if (para) { if (v) escribe("systemd: arrancar bluetooth.service", [&] { quiere = true; bus::llama(bus::sistema(), "org.freedesktop.systemd1", "/org/freedesktop/systemd1", "org.freedesktop.systemd1.Manager", "StartUnit", g_variant_new("(ss)", "bluetooth.service", "replace"), [this](GVariant *, const bus::Fallo &f) { if (f) { quiere = false; if (!f.nombre.contains("InteractiveAuthorizationRequired") && !f.nombre.contains("AccessDenied")) Nucleo::uno()->avisa("No se pudo arrancar el servicio de Bluetooth", true); } Q_EMIT cambia(); for (int t : {500, 1500, 3500}) QTimer::singleShot(t, this, &Bt::lee); }, 120000, true); }); Q_EMIT cambia(); return; }   // polkit pide la clave; solo dura hasta reiniciar
    escribe(QString("BlueZ: Bluetooth ") + (v ? "encendido" : "apagado"), [&] { bus::pon(bus::sistema(), BZ, ad, "org.bluez.Adapter1", "Powered", g_variant_new_boolean(v), [this](GVariant *, const bus::Fallo &f) { if (f) Nucleo::uno()->avisa(f.nombre.contains("Blocked") ? "El Bluetooth está bloqueado por el modo avión" : "No se pudo cambiar el Bluetooth", true); pronto.start(); }); });
}
void Bt::renombra(const QString &n) { if (n.trimmed().isEmpty()) return; if (simula()) { nom = n; anota("BlueZ: nombre visible = " + n); Q_EMIT cambia(); return; } escribe("BlueZ: cambiar el nombre visible", [&] { bus::pon(bus::sistema(), BZ, ad, "org.bluez.Adapter1", "Alias", g_variant_new_string(n.toUtf8().constData())); }); }
void Bt::ponVisible(bool v) { if (simula()) { vis = v; anota(QString("BlueZ: visible = ") + (v ? "sí" : "no")); Q_EMIT cambia(); return; } escribe("BlueZ: cambiar visibilidad", [&] { bus::pon(bus::sistema(), BZ, ad, "org.bluez.Adapter1", "Discoverable", g_variant_new_boolean(v)); }); }
void Bt::conecta(const QString &r) {
    if (simula()) { anota("BlueZ: conectar «" + nombreDe(r) + "»"); if (auto *x = halla(gua, r)) { (*x)["estado"] = "Conectando…"; (*x)["ocupado"] = true; Q_EMIT cambia(); } QTimer::singleShot(1200, this, [this, r] { if (auto *x = halla(gua, r)) { QVariantMap m = *x; m["estado"] = "Conectado"; m["on"] = true; m["ocupado"] = false; gua.removeIf([&](const QVariant &v) { return v.toMap()["ruta"] == r; }); con << m; Q_EMIT cambia(); } }); return; }
    escribe("BlueZ: conectar un dispositivo", [&] { ocupado(r, "Conectando…"); bus::llama(bus::sistema(), BZ, r, "org.bluez.Device1", "Connect", nullptr, [this, r](GVariant *, const bus::Fallo &f) { ocupado(r, {}); if (f && !f.nombre.contains("AlreadyConnected")) Nucleo::uno()->avisa(motivo(f), true); }, 40000); });
}
void Bt::desconecta(const QString &r) {
    if (simula()) { anota("BlueZ: desconectar «" + nombreDe(r) + "»"); if (auto *x = halla(con, r)) { QVariantMap m = *x; m["estado"] = "Guardado"; m["on"] = false; con.removeIf([&](const QVariant &v) { return v.toMap()["ruta"] == r; }); gua.prepend(m); Q_EMIT cambia(); } return; }
    escribe("BlueZ: desconectar un dispositivo", [&] { ocupado(r, "Desconectando…"); bus::llama(bus::sistema(), BZ, r, "org.bluez.Device1", "Disconnect", nullptr, [this, r](GVariant *, const bus::Fallo &) { ocupado(r, {}); }); });
}
void Bt::empareja(const QString &r) {
    if (simula()) { anota("BlueZ: emparejar «" + nombreDe(r) + "»"); if (auto *x = halla(dis, r)) { (*x)["estado"] = "Emparejando…"; (*x)["ocupado"] = true; } tarea["yo"] = r; Q_EMIT cambia(); QTimer::singleShot(700, this, [this, r] { Q_EMIT pide("confirma", nombreDe(r), "482 913"); }); return; }
    escribe("BlueZ: emparejar un dispositivo", [&] { agente(true); ocupado(r, "Emparejando…"); bus::llama(bus::sistema(), BZ, r, "org.bluez.Device1", "Pair", nullptr, [this, r](GVariant *, const bus::Fallo &f) { Q_EMIT noPide(); if (f && !f.nombre.contains("AlreadyExists")) { ocupado(r, {}); Nucleo::uno()->avisa(motivo(f), true); return; }
        bus::pon(bus::sistema(), BZ, r, "org.bluez.Device1", "Trusted", g_variant_new_boolean(TRUE)); ocupado(r, "Conectando…"); bus::llama(bus::sistema(), BZ, r, "org.bluez.Device1", "Connect", nullptr, [this, r](GVariant *, const bus::Fallo &) { ocupado(r, {}); }, 40000); }, 90000); });
}
void Bt::olvida(const QString &r) {
    if (simula()) { anota("BlueZ: olvidar «" + nombreDe(r) + "»"); auto q = [&](const QVariant &v) { return v.toMap()["ruta"] == r; }; con.removeIf(q); gua.removeIf(q); Q_EMIT cambia(); return; }
    escribe("BlueZ: olvidar un dispositivo", [&] { bus::llama(bus::sistema(), BZ, ad, "org.bluez.Adapter1", "RemoveDevice", g_variant_new("(o)", r.toUtf8().constData()), [this](GVariant *, const bus::Fallo &f) { if (f) Nucleo::uno()->avisa("No se pudo olvidar el dispositivo", true); pronto.start(); }); });
}
// ---- agente: BlueZ pregunta por aqui los codigos mientras la pagina esta abierta
void Bt::pregunta(GDBusMethodInvocation *i, const QString &t, const QString &r, const QString &c) { if (inv) g_dbus_method_invocation_return_dbus_error(inv, "org.bluez.Error.Canceled", ""); inv = t == "muestra" ? nullptr : i; invTipo = t; if (t == "muestra") g_dbus_method_invocation_return_value(i, nullptr); Q_EMIT pide(t, nombreDe(r), c); }
void Bt::responde(bool si, const QString &codigo) {
    if (simula()) { const QString r = tarea["yo"].toString(); tarea.clear(); anota(QString("BlueZ: código ") + (si ? "aceptado" : "rechazado")); if (auto *x = halla(dis, r)) { QVariantMap m = *x; m["ocupado"] = false; if (si) { m["estado"] = "Conectado"; m["on"] = m["guardado"] = true; dis.removeIf([&](const QVariant &v) { return v.toMap()["ruta"] == r; }); con << m; } else { m["estado"] = ""; *x = m; } Q_EMIT cambia(); } return; }
    if (!inv) return; GDBusMethodInvocation *i = inv; inv = nullptr; if (!si) { g_dbus_method_invocation_return_dbus_error(i, "org.bluez.Error.Rejected", ""); return; }
    if (invTipo == "codigo") g_dbus_method_invocation_return_value(i, g_variant_new("(s)", codigo.toUtf8().constData())); else if (invTipo == "clave") g_dbus_method_invocation_return_value(i, g_variant_new("(u)", codigo.toUInt())); else g_dbus_method_invocation_return_value(i, nullptr);
}
static void llega(GDBusConnection *, const gchar *, const gchar *, const gchar *, const gchar *m, GVariant *p, GDBusMethodInvocation *i, gpointer) {
    Bt *b = Bt::uno(); const char *o = "", *t = ""; guint32 u = 0; guint16 e = 0; const QByteArray n(m);
    if (n == "RequestConfirmation") { g_variant_get(p, "(&ou)", &o, &u); const QString c = QString("%1").arg(u, 6, 10, QChar('0')); b->pregunta(i, "confirma", o, c.left(3) + " " + c.mid(3)); }
    else if (n == "DisplayPasskey") { g_variant_get(p, "(&ouq)", &o, &u, &e); const QString c = QString("%1").arg(u, 6, 10, QChar('0')); b->pregunta(i, "muestra", o, c.left(3) + " " + c.mid(3)); }
    else if (n == "DisplayPinCode") { g_variant_get(p, "(&o&s)", &o, &t); b->pregunta(i, "muestra", o, QString::fromUtf8(t)); }
    else if (n == "RequestPinCode") { g_variant_get(p, "(&o)", &o); b->pregunta(i, "codigo", o, {}); } else if (n == "RequestPasskey") { g_variant_get(p, "(&o)", &o); b->pregunta(i, "clave", o, {}); }
    else if (n == "RequestAuthorization") { g_variant_get(p, "(&o)", &o); b->pregunta(i, "permiso", o, {}); } else if (n == "AuthorizeService") { g_variant_get(p, "(&o&s)", &o, &t); b->pregunta(i, "permiso", o, {}); }
    else { if (n == "Cancel") Q_EMIT b->noPide(); g_dbus_method_invocation_return_value(i, nullptr); }
}
void Bt::agente(bool v) {
    if (ensayo() || !bus::sistema()) return;
    if (v && !regA) { static GDBusNodeInfo *n = g_dbus_node_info_new_for_xml("<node><interface name='org.bluez.Agent1'><method name='Release'/><method name='Cancel'/><method name='RequestPinCode'><arg type='o' direction='in'/><arg type='s' direction='out'/></method><method name='DisplayPinCode'><arg type='o' direction='in'/><arg type='s' direction='in'/></method>"
            "<method name='RequestPasskey'><arg type='o' direction='in'/><arg type='u' direction='out'/></method><method name='DisplayPasskey'><arg type='o' direction='in'/><arg type='u' direction='in'/><arg type='q' direction='in'/></method><method name='RequestConfirmation'><arg type='o' direction='in'/><arg type='u' direction='in'/></method>"
            "<method name='RequestAuthorization'><arg type='o' direction='in'/></method><method name='AuthorizeService'><arg type='o' direction='in'/><arg type='s' direction='in'/></method></interface></node>", nullptr); static const GDBusInterfaceVTable t = {llega, nullptr, nullptr, {nullptr}};
        regA = g_dbus_connection_register_object(bus::sistema(), AG, n->interfaces[0], &t, nullptr, nullptr, nullptr); bus::llama(bus::sistema(), BZ, "/org/bluez", "org.bluez.AgentManager1", "RegisterAgent", g_variant_new("(os)", AG, "KeyboardDisplay")); }
    else if (!v && regA) { bus::llama(bus::sistema(), BZ, "/org/bluez", "org.bluez.AgentManager1", "UnregisterAgent", g_variant_new("(o)", AG)); g_dbus_connection_unregister_object(bus::sistema(), regA); regA = 0; }
}
QString Bt::resumen() const { if (!listo) return {}; if (!hayA && !para) return "No disponible"; if (!on) return "Desactivado"; return con.isEmpty() ? QString("Activado") : con.size() == 1 ? con[0].toMap()["nombre"].toString() : QString::number(con.size()) + " conectados"; }
void Bt::inventa() {
    if (listo) return; listo = hayA = on = true; nom = "PC de prueba"; auto d = [](const char *r, const char *n, const char *i, const char *e, bool c, bool g) { return QVariantMap{{"ruta", r}, {"nombre", QString::fromUtf8(n)}, {"icono", i}, {"estado", QString::fromUtf8(e)}, {"on", c}, {"guardado", g}, {"ocupado", false}}; };
    con = {d("/d1", "Teclado de ejemplo", "keyboard", "Conectado | Batería 80 %", true, true)}; gua = {d("/d2", "Auriculares de prueba", "headphones", "Guardado", false, true), d("/d3", "Altavoz del salón", "speaker", "Guardado", false, true)}; dis = {d("/d4", "Mando inventado", "sports_esports", "", false, false), d("/d5", "Teléfono de prueba", "smartphone", "", false, false)}; Q_EMIT cambia();
}
