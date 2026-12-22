#include "bus.h"
#include "red.h"
#include "nucleo.h"
#include <algorithm>
static const char *NM = "org.freedesktop.NetworkManager", *RAIZ = "/org/freedesktop/NetworkManager";
#define NMI "org.freedesktop.NetworkManager"
Red *Red::uno() { static auto *r = new Red; return r; }
Red::Red() {
    pronto.setSingleShot(true); pronto.setInterval(120); luego.setSingleShot(true); luego.setInterval(1800); rueda.setInterval(15000); finBusca.setSingleShot(true); finBusca.setInterval(4000);
    connect(&pronto, &QTimer::timeout, this, &Red::lee); connect(&luego, &QTimer::timeout, this, &Red::lee); connect(&rueda, &QTimer::timeout, this, [this] { escanea(false); });   // los rastreos de rutina no mueven nada en pantalla
    connect(&finBusca, &QTimer::timeout, this, [this] { busca = false; Q_EMIT buscandoCambia(); });
    connect(Nucleo::uno(), &Nucleo::visibleCambia, this, [this] { base(Nucleo::uno()->visible()); }); base(Nucleo::uno()->visible());
}
void Red::base(bool v) {
    if (simula()) { if (v && !listo) inventa(); return; }
    if (v && !sBase) { sBase = bus::escucha(bus::sistema(), NM, "org.freedesktop.DBus.Properties", "PropertiesChanged", RAIZ, [this](const QString &, const QString &, const QString &, GVariant *) { if (!pronto.isActive()) pronto.start(); }); lee(); }
    else if (!v) { bus::calla(bus::sistema(), sBase); pronto.stop(); luego.stop(); }
}
void Red::mira(bool p) {
    pagina = p; if (!p) { rueda.stop(); if (!simula()) bus::calla(bus::sistema(), sTodo); return; } if (simula()) { inventa(); escanea(); rueda.start(); return; }
    if (!sTodo) sTodo = bus::escucha(bus::sistema(), NM, nullptr, nullptr, nullptr, [this](const QString &, const QString &, const QString &n, GVariant *d) { // la intensidad cambia a cada rato: esas señales pueden esperar
        const char *i = ""; if (n == "PropertiesChanged" && g_variant_is_of_type(d, G_VARIANT_TYPE("(sa{sv}as)"))) g_variant_get_child(d, 0, "&s", &i); const QString q = QString::fromUtf8(i); if (q.endsWith(".Statistics")) return;
        if (q.endsWith(".AccessPoint") || q.endsWith(".Wireless") || n == "AccessPointAdded" || n == "AccessPointRemoved" || n.startsWith("Interfaces")) { if (!luego.isActive()) luego.start(); } else if (!pronto.isActive()) pronto.start(); });
    lee(); escanea(); rueda.start();
}
void Red::actualiza() { escanea(); }
void Red::escanea(bool seVe) {
    if (!act || !hayW) return; if (seVe) { busca = true; Q_EMIT buscandoCambia(); finBusca.start(); } if (simula()) return; if (ensayo()) return;   // buscar tambien toca la radio: en ensayo no
    bus::llama(bus::sistema(), NM, disp, NMI ".Device.Wireless", "RequestScan", g_variant_new("(a{sv})", nullptr), [this](GVariant *, const bus::Fallo &) { luego.start(); });
}
void Red::lee() {
    if (leyendo) { otra = true; return; } leyendo = true;
    bus::llama(bus::sistema(), NM, "/org/freedesktop", "org.freedesktop.DBus.ObjectManager", "GetManagedObjects", nullptr, [this](GVariant *r, const bus::Fallo &f) {
        leyendo = false; if (f) { listo = true; hayW = act = false; con.clear(); gua.clear(); dis.clear(); cab.clear(); vpn.clear(); Q_EMIT cambia(); return; }
        GVariant *m = g_variant_get_child_value(r, 0); obj = bus::qv(m).toMap(); g_variant_unref(m);
        for (auto i = obj.constBegin(); i != obj.constEnd(); ++i) if (i->toMap().contains(NMI ".Settings.Connection") && !cfg.contains(i.key())) { const QString k = i.key(); cfg[k] = {}; bus::llama(bus::sistema(), NM, k, NMI ".Settings.Connection", "GetSettings", nullptr, [this, k](GVariant *r, const bus::Fallo &f) { if (f) { cfg.remove(k); return; } GVariant *m = g_variant_get_child_value(r, 0); cfg[k] = bus::qv(m).toMap(); g_variant_unref(m); if (!pronto.isActive()) pronto.start(20); }); }
        for (auto i = cfg.begin(); i != cfg.end();) i = obj.contains(i.key()) ? std::next(i) : cfg.erase(i);
        monta(); if (otra) { otra = false; pronto.start(); } });
}
static QString seguridad(const QVariantMap &a) { const uint f = a["Flags"].toUInt(), w = a["WpaFlags"].toUInt(), r = a["RsnFlags"].toUInt(), t = w | r; if (t & 0x2200) return "empresa"; if (t & 0x100) return "wpa"; if (t & 0x400) return "sae"; if (t & 0x1800) return ""; return f & 1 ? "wep" : ""; }
static QString banda(uint f) { return f >= 5925 ? "6G" : f >= 4900 ? "5G" : ""; }
void Red::monta() {
    const QVariantMap nm = obj[RAIZ].toMap()[NM].toMap(); act = nm["WirelessEnabled"].toBool(); bloq = !nm["WirelessHardwareEnabled"].toBool(); QVariantMap dev, wif; QString rd; QVariantList c2, v2, m2, g2, d2; QVariantMap co;
    auto estado = [](uint s) -> QString { return s >= 100 && s < 110 ? "Conectado" : s >= 40 && s < 100 ? "Conectando…" : s == 20 ? "Sin cable" : s == 10 ? "Sin gestionar" : "Desconectado"; };
    for (auto i = obj.constBegin(); i != obj.constEnd(); ++i) { const QVariantMap o = i->toMap(); if (!o.contains(NMI ".Device")) continue; const QVariantMap d = o[NMI ".Device"].toMap(); const uint t = d["DeviceType"].toUInt();
        if (t == 2 && rd.isEmpty()) { rd = i.key(); dev = d; wif = o[NMI ".Device.Wireless"].toMap(); }
        if (t == 1) { const QVariantMap w = o[NMI ".Device.Wired"].toMap(), ip = obj[d["Ip4Config"].toString()].toMap()[NMI ".IP4Config"].toMap(); const QVariantList ad = ip["AddressData"].toList(); c2 << QVariantMap{{"nombre", d["Interface"]}, {"estado", estado(d["State"].toUInt())}, {"on", d["State"].toUInt() == 100}, {"velocidad", w["Speed"].toUInt() ? QString::number(w["Speed"].toUInt()) + " Mb/s" : QString()}, {"ip", ad.isEmpty() ? QString() : ad[0].toMap()["address"].toString()}}; } }
    disp = rd; hayW = !rd.isEmpty(); QHash<QString, QString> porSsid;   // ssid -> conexion guardada
    QHash<QString, QVariantMap> activas; for (auto i = obj.constBegin(); i != obj.constEnd(); ++i) { const QVariantMap a = i->toMap()[NMI ".Connection.Active"].toMap(); if (!a.isEmpty()) { QVariantMap x = a; x["yo"] = i.key(); activas[a["Connection"].toString()] = x; } }
    for (auto i = cfg.constBegin(); i != cfg.constEnd(); ++i) { const QVariantMap k = i->value("connection").toMap(); const QString t = k["type"].toString(); const uint s = activas.value(i.key())["State"].toUInt();
        if (t == "802-11-wireless") { const QVariantMap w = i->value("802-11-wireless").toMap(); if (w["mode"].toString() == "ap") continue; const QString n = QString::fromUtf8(w["ssid"].toByteArray()); porSsid[n] = i.key(); m2 << QVariantMap{{"ssid", n}, {"ruta", i.key()}, {"segura", i->contains("802-11-wireless-security")}, {"seg", i->contains("802-11-wireless-security") ? "wpa" : ""}, {"ultima", k["timestamp"]}}; }
        else if (t == "vpn" || t == "wireguard") v2 << QVariantMap{{"nombre", k["id"]}, {"tipo", t == "vpn" ? "VPN" : "WireGuard"}, {"on", s == 2}, {"estado", s == 2 ? "Conectada" : s == 1 ? "Conectando…" : "Desconectada"}}; }
    std::sort(m2.begin(), m2.end(), [](const QVariant &a, const QVariant &b) { return a.toMap()["ultima"].toULongLong() > b.toMap()["ultima"].toULongLong(); });
    if (act && hayW) {
        QHash<QString, QVariantMap> red; const QString apA = wif["ActiveAccessPoint"].toString(); const QVariantMap ac = obj[dev["ActiveConnection"].toString()].toMap()[NMI ".Connection.Active"].toMap(); const uint st = dev["State"].toUInt(); QString ssA;
        if (!ac.isEmpty() && st >= 40 && st <= 100) { const QString k = ac["Connection"].toString(); ssA = QString::fromUtf8(cfg.value(k)["802-11-wireless"].toMap()["ssid"].toByteArray()); const QVariantMap a = obj[apA].toMap()[NMI ".AccessPoint"].toMap(); if (ssA.isEmpty()) ssA = QString::fromUtf8(a["Ssid"].toByteArray());
            if (!ssA.isEmpty()) co = {{"ssid", ssA}, {"ruta", k}, {"activa", dev["ActiveConnection"]}, {"fuerza", a.isEmpty() ? 60 : a["Strength"].toInt()}, {"segura", !seguridad(a).isEmpty()}, {"seg", seguridad(a)}, {"banda", banda(a["Frequency"].toUInt())}, {"estado", estado(st)}, {"on", st == 100}}; }
        for (const QString &p : wif["AccessPoints"].toStringList()) { const QVariantMap a = obj[p].toMap()[NMI ".AccessPoint"].toMap(); const QString s = QString::fromUtf8(a["Ssid"].toByteArray()); if (s.isEmpty() || s == ssA) continue; const int f = a["Strength"].toInt(); if (red.contains(s) && red[s]["fuerza"].toInt() >= f) continue; const QString q = seguridad(a);
            red[s] = {{"ssid", s}, {"ap", p}, {"fuerza", f}, {"segura", !q.isEmpty()}, {"seg", q}, {"banda", banda(a["Frequency"].toUInt())}, {"ruta", porSsid.value(s)}}; }
        QList<QVariantMap> l = red.values(); std::sort(l.begin(), l.end(), [](const QVariantMap &a, const QVariantMap &b) { const int x = a["fuerza"].toInt() / 20, y = b["fuerza"].toInt() / 20; return x != y ? x > y : a["ssid"].toString().localeAwareCompare(b["ssid"].toString()) < 0; });
        for (const QVariantMap &x : l) (x["ruta"].toString().isEmpty() ? d2 : g2) << x;
    }
    con = co; gua = g2; dis = d2; cab = c2; vpn = v2; mem = m2; listo = true;
    if (!pend.ssid.isEmpty() && !pend.act.isEmpty()) { // conexion en marcha: ¿llego o fallo?
        const QVariantMap a = obj[pend.act].toMap()[NMI ".Connection.Active"].toMap(); const uint s = a["State"].toUInt(); if (!a.isEmpty()) pend.vista = true;
        const QVariantList sr = dev["StateReason"].toList(); const uint st = sr.value(0).toUInt(), rz = sr.value(1).toUInt(); const bool malaClave = st == 60 && rz >= 7 && rz <= 11;   // pide otra clave porque el punto de acceso rechazo la nuestra (60 sin motivo es un paso normal)
        if (s == 2) { const QString n = pend.ssid; pend = {}; Q_EMIT resultado(n, true, {}); } else if ((a.isEmpty() && pend.vista) || s >= 3 || (pend.nueva && malaClave)) fallo(pend.nueva ? "No se pudo conectar. Revisa la contraseña." : "No se pudo conectar a la red."); }
    Q_EMIT cambia();
}
void Red::fallo(const QString &m) { const auto p = pend; pend = {}; if (p.nueva && !p.con.isEmpty()) bus::llama(bus::sistema(), NM, p.con, NMI ".Settings.Connection", "Delete", nullptr); Q_EMIT resultado(p.ssid, false, m); }
void Red::cancela() { if (pend.ssid.isEmpty()) return; const auto p = pend; pend = {}; if (simula() && con["on"] == false) { con.clear(); Q_EMIT cambia(); } if (!simula() && !p.act.isEmpty()) escribe("cancelar la conexión", [&] { bus::llama(bus::sistema(), NM, RAIZ, NM, "DeactivateConnection", g_variant_new("(o)", p.act.toUtf8().constData())); if (p.nueva && !p.con.isEmpty()) bus::llama(bus::sistema(), NM, p.con, NMI ".Settings.Connection", "Delete", nullptr); }); }
void Red::enciende(bool v) {
    if (simula()) { act = v; anota(QString("NetworkManager: Wi-Fi ") + (v ? "activado" : "desactivado")); if (v) { fase = 0; listo = false; inventa(); escanea(); } else { con.clear(); gua.clear(); dis.clear(); } Q_EMIT cambia(); return; }
    escribe(QString("NetworkManager: Wi-Fi ") + (v ? "activado" : "desactivado"), [&] { act = v; Q_EMIT cambia(); bus::pon(bus::sistema(), NM, RAIZ, NM, "WirelessEnabled", g_variant_new_boolean(v), [this](GVariant *, const bus::Fallo &f) { if (f) Nucleo::uno()->avisa("No se pudo cambiar el Wi-Fi", true); pronto.start(); }); });
}
void Red::anade(const QString &ssid, const QString &seg, const QString &clave, const QString &ap, bool oculta) {
    GVariantBuilder c, s; g_variant_builder_init(&c, G_VARIANT_TYPE("a{sa{sv}}"));
    g_variant_builder_init(&s, G_VARIANT_TYPE("a{sv}")); g_variant_builder_add(&s, "{sv}", "type", g_variant_new_string("802-11-wireless")); g_variant_builder_add(&s, "{sv}", "id", g_variant_new_string(ssid.toUtf8().constData())); g_variant_builder_add(&c, "{sa{sv}}", "connection", &s);
    const QByteArray b = ssid.toUtf8(); g_variant_builder_init(&s, G_VARIANT_TYPE("a{sv}")); g_variant_builder_add(&s, "{sv}", "ssid", g_variant_new_fixed_array(G_VARIANT_TYPE_BYTE, b.constData(), gsize(b.size()), 1)); g_variant_builder_add(&s, "{sv}", "mode", g_variant_new_string("infrastructure")); if (oculta) g_variant_builder_add(&s, "{sv}", "hidden", g_variant_new_boolean(TRUE)); g_variant_builder_add(&c, "{sa{sv}}", "802-11-wireless", &s);
    if (!seg.isEmpty()) { const QByteArray k = clave.toUtf8(); g_variant_builder_init(&s, G_VARIANT_TYPE("a{sv}")); g_variant_builder_add(&s, "{sv}", "key-mgmt", g_variant_new_string(seg == "wep" ? "none" : seg == "sae" ? "sae" : "wpa-psk")); g_variant_builder_add(&s, "{sv}", seg == "wep" ? "wep-key0" : "psk", g_variant_new_string(k.constData())); g_variant_builder_add(&c, "{sa{sv}}", "802-11-wireless-security", &s); }
    pend = {ssid, {}, {}, true, false};
    bus::llama(bus::sistema(), NM, RAIZ, NM, "AddAndActivateConnection", g_variant_new("(a{sa{sv}}oo)", &c, disp.toUtf8().constData(), ap.isEmpty() ? "/" : ap.toUtf8().constData()), [this, ssid](GVariant *r, const bus::Fallo &f) {
        if (f) { pend = {}; Q_EMIT resultado(ssid, false, f.nombre.contains("InvalidProperty") ? "La contraseña no es válida." : "No se pudo conectar a la red."); return; }
        const char *a, *b; g_variant_get(r, "(&o&o)", &a, &b); if (pend.ssid != ssid) return; pend.con = a; pend.act = b; pronto.start(); }, 60000);
}
void Red::conecta(const QVariantMap &r, const QString &clave) {
    const QString n = r["ssid"].toString(), ruta = r["ruta"].toString();
    if (simula()) { anota("NetworkManager: conectar a «" + n + "»" + (clave.isEmpty() ? "" : " con contraseña")); pend.ssid = n;
        if (clave == "incorrecta") { QTimer::singleShot(900, this, [this, n] { if (pend.ssid == n) { pend = {}; Q_EMIT resultado(n, false, "No se pudo conectar. Revisa la contraseña."); } }); return; }
        QVariantMap vieja = con; auto quita = [&](QVariantList &l) { l.removeIf([&](const QVariant &v) { return v.toMap()["ssid"] == n; }); }; quita(gua); quita(dis); if (!vieja.isEmpty()) { vieja.remove("estado"); gua.prepend(vieja); } con = r; con["ruta"] = ruta.isEmpty() ? "/nueva" : ruta; con["estado"] = "Conectando…"; con["on"] = false; Q_EMIT cambia();
        QTimer::singleShot(1500, this, [this, n] { if (pend.ssid != n) return; pend = {}; con["estado"] = "Conectado"; con["on"] = true; Q_EMIT cambia(); Q_EMIT resultado(n, true, {}); }); return; }
    escribe("NetworkManager: conectar a una red " + QString(ruta.isEmpty() ? "nueva" : "guardada"), [&] {
        if (ruta.isEmpty() || !clave.isEmpty()) { anade(n, r["seg"].toString(), clave, r["ap"].toString(), false); return; }
        pend = {n, ruta, {}, false, false}; bus::llama(bus::sistema(), NM, RAIZ, NM, "ActivateConnection", g_variant_new("(ooo)", ruta.toUtf8().constData(), disp.toUtf8().constData(), r["ap"].toString().isEmpty() ? "/" : r["ap"].toString().toUtf8().constData()), [this, n](GVariant *r, const bus::Fallo &f) { if (f) { pend = {}; Q_EMIT resultado(n, false, "No se pudo conectar a la red."); return; } const char *a; g_variant_get(r, "(&o)", &a); if (pend.ssid == n) pend.act = a; pronto.start(); }, 60000); });
}
void Red::conectaOculta(const QString &s, const QString &seg, const QString &clave) { if (simula()) { conecta({{"ssid", s}, {"seg", seg}, {"segura", !seg.isEmpty()}, {"fuerza", 55}}, clave); return; } escribe("NetworkManager: añadir una red oculta", [&] { anade(s, seg, clave, {}, true); }); }
void Red::desconecta() {
    if (simula()) { anota("NetworkManager: desconectar"); con.remove("estado"); if (!con.isEmpty()) gua.prepend(con); con.clear(); Q_EMIT cambia(); return; }
    escribe("NetworkManager: desconectar el Wi-Fi", [&] { bus::llama(bus::sistema(), NM, disp, NMI ".Device", "Disconnect", nullptr, [](GVariant *, const bus::Fallo &f) { if (f) Nucleo::uno()->avisa("No se pudo desconectar", true); }); });
}
void Red::olvida(const QVariantMap &r) {
    if (simula()) { anota("NetworkManager: olvidar «" + r["ssid"].toString() + "»"); auto quita = [&](QVariantList &l) { l.removeIf([&](const QVariant &v) { return v.toMap()["ssid"] == r["ssid"]; }); }; quita(gua); quita(mem); QVariantMap x = con["ssid"] == r["ssid"] ? con : r; if (con["ssid"] == r["ssid"]) con.clear(); x.remove("ruta"); x.remove("estado"); if (x.contains("fuerza")) dis.prepend(x); Q_EMIT cambia(); return; }
    escribe("NetworkManager: olvidar una red", [&] { bus::llama(bus::sistema(), NM, r["ruta"].toString(), NMI ".Settings.Connection", "Delete", nullptr, [this](GVariant *, const bus::Fallo &f) { if (f) Nucleo::uno()->avisa("No se pudo olvidar la red", true); pronto.start(); }); });
}
static QString lista(const QVariantList &l, const char *k) { QStringList t; for (const QVariant &v : l) t << v.toMap()[k].toString(); return t.join("\n"); }
QVariantList Red::detalles() const { // [titulo, valor]
    if (con.isEmpty()) return {}; QVariantList r; auto p = [&](const char *t, const QString &v) { if (!v.isEmpty()) r << QVariant(QStringList{QString::fromUtf8(t), v}); }; const int f = con["fuerza"].toInt(); const QString s = con["seg"].toString(); p("Estado", con["estado"].toString()); p("Intensidad", f >= 75 ? "Excelente" : f >= 50 ? "Buena" : f >= 25 ? "Regular" : "Débil"); p("Seguridad", s == "sae" ? "WPA3" : s == "wpa" ? "WPA2/WPA3" : s == "wep" ? "WEP" : s == "empresa" ? "WPA de empresa" : "Abierta");
    if (simula()) { p("Velocidad", "433 Mb/s"); p("Banda", "5 GHz"); p("Dirección IP", "192.168.50.23"); p("Puerta de enlace", "192.168.50.1"); p("Máscara", "/24"); p("DNS", "192.168.50.1\n9.9.9.9"); p("Dirección física", "02:00:00:AA:BB:CC"); return r; }
    const QVariantMap d = obj[disp].toMap(), dv = d[NMI ".Device"].toMap(), w = d[NMI ".Device.Wireless"].toMap(), i4 = obj[dv["Ip4Config"].toString()].toMap()[NMI ".IP4Config"].toMap(), i6 = obj[dv["Ip6Config"].toString()].toMap()[NMI ".IP6Config"].toMap(), ap = obj[w["ActiveAccessPoint"].toString()].toMap()[NMI ".AccessPoint"].toMap();
    if (w["Bitrate"].toUInt()) p("Velocidad", QString::number(w["Bitrate"].toUInt() / 1000) + " Mb/s"); if (const uint q = ap["Frequency"].toUInt()) p("Banda", q >= 5925 ? "6 GHz" : q >= 4900 ? "5 GHz" : "2,4 GHz"); p("Dirección IP", lista(i4["AddressData"].toList(), "address")); p("Puerta de enlace", i4["Gateway"].toString()); if (!i4["AddressData"].toList().isEmpty()) p("Máscara", "/" + i4["AddressData"].toList()[0].toMap()["prefix"].toString());
    p("DNS", lista(i4["NameserverData"].toList(), "address")); p("Dirección IPv6", lista(i6["AddressData"].toList(), "address")); p("Dirección física", w["HwAddress"].toString()); return r;
}
QString Red::resumen() const { return !listo ? QString() : !hayW ? "No disponible" : !act ? "Desactivado" : con.isEmpty() ? "Sin conexión" : con["on"].toBool() ? con["ssid"].toString() : con["estado"].toString(); }
void Red::inventa() {
    if (listo) return; listo = hayW = act = true; auto r = [](const char *n, int f, const char *seg, const char *b, const char *ruta) { return QVariantMap{{"ssid", QString::fromUtf8(n)}, {"fuerza", f}, {"segura", *seg != 0}, {"seg", seg}, {"banda", b}, {"ruta", ruta}, {"ap", "/x"}}; };
    con = r("Casa Ejemplo", 82, "wpa", "5G", "/c1"); con["estado"] = "Conectado"; con["on"] = true; gua = {r("Teléfono de prueba", 61, "wpa", "", "/c2")}; dis = {r("Vecindario", 78, "wpa", "", ""), r("Vecindario 5G", 58, "sae", "5G", ""), r("Cafetería abierta", 41, "", "", ""), r("Oficina", 33, "empresa", "", ""), r("Una red con un nombre francamente largo para probar", 18, "wpa", "", "")};
    mem = {con, gua[0], QVariantMap{{"ssid", "Biblioteca"}, {"ruta", "/c3"}, {"segura", false}}}; cab = {QVariantMap{{"nombre", "enp1s0"}, {"estado", "Sin cable"}, {"on", false}}}; vpn = {QVariantMap{{"nombre", "Trabajo de prueba"}, {"tipo", "WireGuard"}, {"on", false}, {"estado", "Desconectada"}}}; Q_EMIT cambia();
}
