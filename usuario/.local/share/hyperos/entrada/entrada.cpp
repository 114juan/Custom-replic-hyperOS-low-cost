#include <lightdm.h>
#include "entrada.h"
#include <QDir>
#include <QFile>
#include <QGuiApplication>
#include <QRegularExpression>
#include <QTimer>
#include <X11/XKBlib.h>
static QString lee(const QString &f) { QFile a(f); return a.open(QIODevice::ReadOnly) ? QString::fromUtf8(a.readAll()).trimmed() : QString(); }
bool Entrada::h24() const { return m_ensayo ? qEnvironmentVariableIsSet("HYPER_24") : lee("/var/lib/hyper-entrada/" + m_usuario) == "24"; }
Entrada::Entrada(bool ensayo) : m_ensayo(ensayo) { mira(); auto *t = new QTimer(this); t->setInterval(20000); connect(t, &QTimer::timeout, this, &Entrada::mira); t->start(); }
bool Entrada::conecta() {
    if (m_ensayo) { m_usuarios = {"persona"}; m_nombres = {"Persona"}; m_sesiones = {""}; pon(0); m_pide = true; return true; }
    g = lightdm_greeter_new(); GError *e = nullptr;
    g_signal_connect(g, "show-prompt", G_CALLBACK(+[](LightDMGreeter *, const gchar *, LightDMPromptType, gpointer y) { static_cast<Entrada *>(y)->pide(); }), this);
    g_signal_connect(g, "show-message", G_CALLBACK(+[](LightDMGreeter *, const gchar *t, LightDMMessageType, gpointer y) { static_cast<Entrada *>(y)->dice(QString::fromUtf8(t)); }), this);
    g_signal_connect(g, "authentication-complete", G_CALLBACK(+[](LightDMGreeter *, gpointer y) { static_cast<Entrada *>(y)->acaba(); }), this);
    if (!lightdm_greeter_connect_to_daemon_sync(g, &e)) { qWarning("sin servicio: %s", e ? e->message : "?"); g_clear_error(&e); return false; }
    QStringList hay; for (GList *l = lightdm_get_sessions(); l; l = l->next) hay << QString::fromUtf8(lightdm_session_get_key(static_cast<LightDMSession *>(l->data)));
    const QString def = QString::fromUtf8(lightdm_greeter_get_default_session_hint(g));
    for (GList *l = lightdm_user_list_get_users(lightdm_user_list_get_instance()); l; l = l->next) {
        auto *u = static_cast<LightDMUser *>(l->data); const QString s = QString::fromUtf8(lightdm_user_get_session(u));
        m_usuarios << QString::fromUtf8(lightdm_user_get_name(u)); m_nombres << QString::fromUtf8(lightdm_user_get_display_name(u)); m_sesiones << (hay.contains(s) ? s : hay.contains(def) ? def : hay.value(0));
    }
    if (m_usuarios.isEmpty()) { qWarning("ninguna cuenta"); return false; }
    pon(qMax(0, m_usuarios.indexOf(QString::fromUtf8(lightdm_greeter_get_select_user_hint(g))))); return true;
}
void Entrada::pon(int i) { m_i = i; m_usuario = m_usuarios[i]; m_nombre = m_nombres[i].isEmpty() ? m_usuario : m_nombres[i]; m_sesion = m_sesiones[i]; Q_EMIT usuarioCambia(); if (!m_ensayo) empieza(); }
void Entrada::otro() { if (m_usuarios.size() > 1 && !m_enviada) pon((m_i + 1) % m_usuarios.size()); }
void Entrada::empieza() {
    m_pide = false; m_dicho.clear(); GError *e = nullptr; if (lightdm_greeter_get_in_authentication(g)) lightdm_greeter_cancel_authentication(g, nullptr);
    if (!lightdm_greeter_authenticate(g, m_usuario.toUtf8().constData(), &e)) { qWarning("authenticate: %s", e ? e->message : "?"); g_clear_error(&e); if (m_enviada) { m_enviada = m_hay = false; Q_EMIT mal("No se pudo comprobar"); } }
}
void Entrada::pide() { if (!m_hay) { m_pide = true; return; } const QByteArray c = m_clave.toUtf8(); m_clave.fill('x'); m_clave.clear(); m_hay = false; lightdm_greeter_respond(g, c.constData(), nullptr); }
void Entrada::prueba(const QString &clave) {
    if (m_enviada) return;
    m_enviada = true;
    if (m_ensayo) { QTimer::singleShot(900, this, [this, clave] { m_enviada = false; if (clave == "hola") Q_EMIT bien(); else Q_EMIT mal("Contraseña incorrecta"); }); return; }
    if (lightdm_greeter_get_is_authenticated(g)) { m_enviada = false; Q_EMIT bien(); return; }   // cuenta sin contraseña
    m_clave = clave; m_hay = true; if (m_pide) { m_pide = false; pide(); } else if (!lightdm_greeter_get_in_authentication(g)) empieza();
}
void Entrada::dice(const QString &t) { m_dicho += t + ' '; }
void Entrada::acaba() {
    const bool mia = m_enviada, si = lightdm_greeter_get_is_authenticated(g); m_enviada = m_hay = m_pide = false; m_clave.clear();
    if (!mia) return;   // si el sistema la rechaza sin haber probado nada (cuenta bloqueada un rato), no se insiste solo: se vuelve a pedir con la siguiente clave
    if (si) { Q_EMIT bien(); return; }
    QString t = "Contraseña incorrecta";
    if (m_dicho.contains("lock", Qt::CaseInsensitive) || m_dicho.contains("bloque", Qt::CaseInsensitive)) { const auto m = QRegularExpression("(\\d+)\\s*min").match(m_dicho); t = m.hasMatch() ? "Demasiados intentos. Espera " + m.captured(1) + " min" : "Demasiados intentos. Espera unos minutos"; }
    const bool espera = t.startsWith("Dem"); Q_EMIT mal(t); if (!espera) empieza();
}
void Entrada::entra() {
    if (m_ensayo) { qInfo("ENSAYO entra"); QCoreApplication::quit(); return; }
    GError *e = nullptr; if (lightdm_greeter_start_session_sync(g, m_sesion.toUtf8().constData(), &e)) { QCoreApplication::quit(); return; }
    qWarning("sesion: %s", e ? e->message : "?"); g_clear_error(&e); Q_EMIT mal("No se pudo abrir la sesión"); empieza();
}
void Entrada::energia(const QString &q) {
    if (m_ensayo) { qInfo("ENSAYO %s", qPrintable(q)); return; }
    GError *e = nullptr; if (q == "apaga") lightdm_shutdown(&e); else if (q == "reinicia") lightdm_restart(&e); else if (q == "suspende") lightdm_suspend(&e);
    if (e) { qWarning("%s: %s", qPrintable(q), e->message); g_error_free(e); }
}
void Entrada::mira() {
    int b = -1; bool c = false, r = false; const QDir p("/sys/class/power_supply");
    for (const QString &x : p.entryList(QDir::Dirs | QDir::NoDotAndDotDot)) { const QString d = p.filePath(x) + '/', t = lee(d + "type"); if (t == "Battery" && b < 0) { bool ok; const int v = lee(d + "capacity").toInt(&ok); if (ok) b = v; } else if (t == "Mains" && lee(d + "online") == "1") c = true; }
    const QDir n("/sys/class/net"); for (const QString &x : n.entryList(QDir::Dirs | QDir::NoDotAndDotDot)) if (QFile::exists(n.filePath(x) + "/wireless") && lee(n.filePath(x) + "/operstate") == "up") r = true;
    if (b != m_bat || c != m_carga || r != m_red) { m_bat = b; m_carga = c; m_red = r; Q_EMIT estadoCambia(); }
}
void Entrada::miraMayus() { auto *x = qGuiApp->nativeInterface<QNativeInterface::QX11Application>(); if (!x || !x->display()) return; unsigned s = 0; XkbGetIndicatorState(x->display(), XkbUseCoreKbd, &s); const bool m = s & 1; if (m != m_mayus) { m_mayus = m; Q_EMIT mayusCambia(); } }
