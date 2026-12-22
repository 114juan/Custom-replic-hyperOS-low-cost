#include "nucleo.h"
#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QGuiApplication>
#include <QProcess>
#include <QSettings>
#include <QStandardPaths>
#include <QTimer>
#include <QWindow>
#include <cstdio>
#include <malloc.h>
bool ensayo() { static const bool e = qEnvironmentVariableIsSet("HYPER_ENSAYO") && qgetenv("HYPER_ENSAYO") != "0"; return e; }
bool simula() { static const bool s = ensayo() && !qEnvironmentVariableIsSet("HYPER_LECTURA"); return s; }
void anota(const QString &q) { std::fprintf(stderr, "ENSAYO: %s\n", q.toUtf8().constData()); std::fflush(stderr); }
void escribe(const QString &q, const std::function<void()> &f) { if (ensayo()) anota(q); else if (f) f(); }
void corre(const QString &prog, const QStringList &a, std::function<void(int, const QString &)> fin) {
    auto *p = new QProcess(qApp); p->setProcessChannelMode(QProcess::MergedChannels); p->setStandardInputFile(QProcess::nullDevice());
    QObject::connect(p, &QProcess::finished, p, [p, fin](int c, QProcess::ExitStatus s) { const QString t = QString::fromUtf8(p->readAll()).trimmed(); p->deleteLater(); if (fin) fin(s == QProcess::NormalExit ? c : -1, t); });
    QObject::connect(p, &QProcess::errorOccurred, p, [p, fin, prog](QProcess::ProcessError e) { if (e != QProcess::FailedToStart) return; p->deleteLater(); if (fin) fin(127, "falta el programa «" + prog + "»"); });
    p->start(prog, a);
}
QString llano(const QString &s) { QString r; const QString d = s.normalized(QString::NormalizationForm_D); r.reserve(d.size()); for (const QChar c : d) if (c.category() != QChar::Mark_NonSpacing) r += c.toLower(); return r; }

static QSettings &aj() { static QSettings s(QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + "/hyper-ajustes/recuerdos.ini", QSettings::IniFormat); s.sync(); return s; }
static QVariantMap &finge() { static QVariantMap m; return m; }
Nucleo *Nucleo::uno() { static auto *n = new Nucleo; return n; }
void Nucleo::ponVisible(bool v) { if (v == vis) return; vis = v; Q_EMIT visibleCambia(); }
QVariant Nucleo::recuerdo(const QString &k, const QVariant &d) const {
    const QVariant v = ensayo() && finge().contains(k) ? finge()[k] : aj().value(k, d);
    if (d.typeId() == QMetaType::Bool) return v.toBool(); if (d.typeId() == QMetaType::Int || d.typeId() == QMetaType::Double) return v.toDouble(); return v;
}
void Nucleo::recuerda(const QString &k, const QVariant &v) { finge()[k] = v; escribe("recordar " + k + " = " + v.toString(), [&] { aj().setValue(k, v);
    // la pantalla de inicio de sesion no puede leer la carpeta personal: su instalador deja este archivo a nombre de cada persona
    if (k == "reloj") { QFile f("/var/lib/hyper-entrada/" + qEnvironmentVariable("USER")); if (f.exists() && f.open(QIODevice::WriteOnly)) f.write(v.toString().toUtf8()); } }); }
void Nucleo::lanza(const QString &o) {
    escribe("abrir programa: " + o, [&] { const QStringList l = QProcess::splitCommand(o); if (l.isEmpty()) return; if (!QProcess::startDetached(l[0], l.mid(1), QDir::homePath())) avisa("No se pudo abrir «" + l[0] + "»", true); });
}
bool Nucleo::hay(const QString &p) const { return !QStandardPaths::findExecutable(p).isEmpty(); }
void Nucleo::recorta() { malloc_trim(0); }
void Nucleo::quizaSal() {
    static QTimer *t = nullptr; if (!t) { t = new QTimer(this); t->setSingleShot(true); t->setInterval(180000); connect(t, &QTimer::timeout, qApp, [] { for (QWindow *w : QGuiApplication::topLevelWindows()) if (w->isVisible()) return; QCoreApplication::quit(); }); }
    for (QWindow *w : QGuiApplication::topLevelWindows()) if (w->isVisible()) return; t->start();
}
