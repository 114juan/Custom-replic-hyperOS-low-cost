#include "bloqueo.h"
#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QGuiApplication>
#include <QProcess>
#include <QRegularExpression>
#include <QSocketNotifier>
#include <QTimer>
#include <X11/XKBlib.h>
#include <cerrno>
#include <fcntl.h>
#include <cstdio>
#include <cstring>
#include <memory>
#include <pwd.h>
#include <security/pam_appl.h>
#include <sys/timerfd.h>
#include <thread>
#include <unistd.h>
static QString lee(const QString &f) { QFile a(f); return a.open(QIODevice::ReadOnly) ? QString::fromUtf8(a.readAll()).trimmed() : QString(); }
Bloqueo::Bloqueo() {
    if (const passwd *p = getpwuid(getuid())) { m_usuario = p->pw_name; m_nombre = QString::fromUtf8(p->pw_gecos).section(',', 0, 0).trimmed(); if (m_nombre.isEmpty()) m_nombre = QString::fromUtf8(p->pw_name); }
    m_h24 = lee(QDir::homePath() + "/.config/hyper-ajustes/recuerdos.ini").split('\n').contains("reloj=24");
    mira(); miraSueno(); auto *t = new QTimer(this); t->setInterval(20000); connect(t, &QTimer::timeout, this, &Bloqueo::mira); t->start(); vigilaReloj();
}
// tiempo total que ha pasado suspendido: la diferencia entre el reloj que cuenta el sueño y el que no
static double suspendido() { timespec a, b; clock_gettime(CLOCK_BOOTTIME, &a); clock_gettime(CLOCK_MONOTONIC, &b); return a.tv_sec - b.tv_sec + (a.tv_nsec - b.tv_nsec) / 1e9; }
static const char *apunte() { static char f[300]; if (!*f) if (const char *r = getenv("XDG_RUNTIME_DIR")) snprintf(f, sizeof f, "%.250s/hyper-bloqueo.sueno", r); return f; }
void apuntaSueno() { char b[40]; const int n = snprintf(b, sizeof b, "%.3f", suspendido()), f = open(apunte(), O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC, 0600); if (f >= 0) { if (write(f, b, n) < 0) {} close(f); } }   // al entrar en la sesion y cada vez que se desbloquea
void Bloqueo::miraSueno() { const bool d = suspendido() > lee(apunte()).toDouble() + .3; if (d != m_dormida) { m_dormida = d; Q_EMIT dormidaCambia(); } }
// al despertar de una suspension (o si cambia la hora) el nucleo cancela este temporizador: asi la hora se pone bien en el acto, sin esperar al minuto
void Bloqueo::vigilaReloj() {
    m_reloj = timerfd_create(CLOCK_REALTIME, TFD_CLOEXEC | TFD_NONBLOCK); if (m_reloj < 0) return;
    static const auto arma = [](int f) { itimerspec s{}; s.it_value.tv_sec = time(nullptr) + 10L * 365 * 86400; timerfd_settime(f, TFD_TIMER_ABSTIME | TFD_TIMER_CANCEL_ON_SET, &s, nullptr); }; arma(m_reloj);
    auto *n = new QSocketNotifier(m_reloj, QSocketNotifier::Read, this); connect(n, &QSocketNotifier::activated, this, [this] { quint64 v; if (read(m_reloj, &v, sizeof v) < 0 && errno == EAGAIN) return; arma(m_reloj); mira(); miraSueno(); Q_EMIT despierta(); });
}
namespace { struct Charla { QByteArray clave; bool dada = false; QString dicho; }; }
static int conversa(int n, const pam_message **m, pam_response **r, void *y) {
    auto *c = static_cast<Charla *>(y); if (n <= 0 || n > PAM_MAX_NUM_MSG) return PAM_CONV_ERR;
    auto *a = static_cast<pam_response *>(calloc(n, sizeof(pam_response))); if (!a) return PAM_BUF_ERR;
    for (int i = 0; i < n; i++) {
        const int s = m[i]->msg_style;
        if (s == PAM_ERROR_MSG || s == PAM_TEXT_INFO) { c->dicho += QString::fromLocal8Bit(m[i]->msg) + ' '; continue; }
        if ((s == PAM_PROMPT_ECHO_OFF || s == PAM_PROMPT_ECHO_ON) && !c->dada) { c->dada = true; a[i].resp = strdup(c->clave.constData()); if (a[i].resp) continue; }
        for (int j = 0; j < n; j++) if (a[j].resp) { explicit_bzero(a[j].resp, strlen(a[j].resp)); free(a[j].resp); }   // preguntan algo que esta pantalla no sabe contestar
        free(a); return PAM_CONV_ERR;
    }
    *r = a; return PAM_SUCCESS;
}
static void sinEspera(int, unsigned, void *) {}
// mismo servicio y mismos pasos que el cuadro de fabrica: vale solo si pam_authenticate dice que si
static bool comprueba(const QByteArray &usuario, Charla &c) {
    pam_conv v{conversa, &c}; pam_handle_t *h = nullptr;
#ifdef ENSAYO
    int r = pam_start_confdir("ensayo", usuario.constData(), &v, getenv("HYPER_PAM"), &h);
#else
    int r = pam_start("xfce4-screensaver", usuario.constData(), &v, &h);
#endif
    if (r != PAM_SUCCESS || !h) return false;
    const QByteArray d = qgetenv("DISPLAY"); pam_set_item(h, PAM_TTY, d.isEmpty() ? ":0.0" : d.constData()); pam_set_item(h, PAM_FAIL_DELAY, reinterpret_cast<const void *>(sinEspera));
    r = pam_authenticate(h, 0); const bool si = r == PAM_SUCCESS;
    if (si) { pam_acct_mgmt(h, 0); pam_setcred(h, PAM_REINITIALIZE_CRED); }
    pam_end(h, r); return si;
}
void Bloqueo::prueba(const QString &clave) {
    if (m_ocupado || m_pasa || clave.isEmpty()) return;
    m_ocupado = true; auto c = std::make_shared<Charla>(); c->clave = clave.toUtf8();
    std::thread([this, c, u = m_usuario] { const bool si = comprueba(u, *c); explicit_bzero(c->clave.data(), c->clave.size()); QMetaObject::invokeMethod(this, [this, si, c] { acaba(si, c->dicho); }, Qt::QueuedConnection); }).detach();
}
void Bloqueo::acaba(bool si, const QString &dicho) {
    m_ocupado = false; if (si) { m_pasa = true; sinFallos(); apuntaSueno(); Q_EMIT bien(); return; }
    puts("NOTICE=AUTH FAILED"); fflush(stdout); QString t = "Contraseña incorrecta";
    if (dicho.contains("lock", Qt::CaseInsensitive) || dicho.contains("bloque", Qt::CaseInsensitive)) { const auto m = QRegularExpression("(\\d+)\\s*min").match(dicho); t = m.hasMatch() ? "Demasiados intentos. Espera " + m.captured(1) + " min" : "Demasiados intentos. Espera unos minutos"; }
    Q_EMIT mal(t);
}
// solo tras un si de PAM. El bloqueador abre y luego nos cierra; si no lo hiciera, salimos solos
void Bloqueo::entra() { if (!m_pasa) return; puts("RESPONSE=OK"); fflush(stdout); QTimer::singleShot(3000, qApp, &QCoreApplication::quit); }
void Bloqueo::energia(const QString &q) {
    if (q != "suspende") return;
#ifdef ENSAYO
    fputs("ENSAYO suspende\n", stderr);
#else
    QProcess::startDetached("/usr/bin/systemctl", {"suspend"});
#endif
}
void Bloqueo::mira() {
    int b = -1; bool c = false, r = false; const QDir p("/sys/class/power_supply");
    for (const QString &x : p.entryList(QDir::Dirs | QDir::NoDotAndDotDot)) { const QString d = p.filePath(x) + '/', t = lee(d + "type"); if (t == "Battery" && b < 0) { bool ok; const int v = lee(d + "capacity").toInt(&ok); if (ok) b = v; } else if (t == "Mains" && lee(d + "online") == "1") c = true; }
    const QDir n("/sys/class/net"); for (const QString &x : n.entryList(QDir::Dirs | QDir::NoDotAndDotDot)) if (QFile::exists(n.filePath(x) + "/wireless") && lee(n.filePath(x) + "/operstate") == "up") r = true;
    if (b != m_bat || c != m_carga || r != m_red) { m_bat = b; m_carga = c; m_red = r; Q_EMIT estadoCambia(); }
}
void Bloqueo::miraMayus() { auto *x = qGuiApp->nativeInterface<QNativeInterface::QX11Application>(); if (!x || !x->display()) return; unsigned s = 0; XkbGetIndicatorState(x->display(), XkbUseCoreKbd, &s); const bool m = s & 1; if (m != m_mayus) { m_mayus = m; Q_EMIT mayusCambia(); } }
