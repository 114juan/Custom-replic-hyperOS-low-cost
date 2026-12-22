#include "pantalla.h"
#include "nucleo.h"
#include "xf.h"
#include <QCryptographicHash>
#include <QDir>
#include <QFile>
#include <algorithm>
#include <cmath>
#include <X11/Xlib.h>
#include <X11/extensions/Xrandr.h>
#undef Bool
#undef None
struct Eqs { Display *d; Eqs() : d(XOpenDisplay(nullptr)) {} ~Eqs() { if (d) XCloseDisplay(d); } operator Display *() const { return d; } };
Pantalla *Pantalla::uno() { static auto *p = new Pantalla; return p; }
Pantalla::Pantalla() {
    reloj.setInterval(1000); connect(&reloj, &QTimer::timeout, this, [this] { if (--cuenta <= 0) revierte(); else Q_EMIT cuentaCambia(); }); junta.setSingleShot(true); junta.setInterval(30); connect(&junta, &QTimer::timeout, this, &Pantalla::aplicaGamma);
    cal = Nucleo::uno()->recuerdo("lectura.calidez", .45).toDouble(); relee();
    connect(Nucleo::uno(), &Nucleo::visibleCambia, this, [this] { const bool l = Nucleo::uno()->recuerdo("lectura.activo", false).toBool(); if (l != lec) { lec = l; Q_EMIT cambia(); } }); }   // pudo cambiarlo el centro de control
// ---- brillo
static QString luz() { static const QString l = [] { const QDir d("/sys/class/backlight"); const QStringList e = d.entryList(QDir::Dirs | QDir::NoDotAndDotDot); return e.isEmpty() ? QString() : d.filePath(e[0]); }(); return l; }
static double num(const QString &f) { QFile a(f); return a.open(QIODevice::ReadOnly) ? a.readAll().trimmed().toDouble() : 0; }
void Pantalla::ponBrillo(double v) { v = qBound(.03, v, 1.0); if (qAbs(v - br) < .002) return; br = v; pide = v; Q_EMIT cambia(); mandaBrillo(); }
void Pantalla::mandaBrillo() { // un solo brightnessctl a la vez; al acabar manda el ultimo valor pedido
    if (enCurso || pide < 0) return; const int p = qRound(pide * 100); pide = -1; escribe("brillo = " + QString::number(p) + " %", [&] { enCurso = true; corre("brightnessctl", {"-q", "set", QString::number(p) + "%"}, [this](int c, const QString &) { enCurso = false; if (c) Nucleo::uno()->avisa("No se pudo cambiar el brillo", true); mandaBrillo(); }); }); }
// ---- tono calido
static void rgbDe(double k, double *r, double *g, double *b) { const double t = k / 100; auto c = [](double x) { return qBound(0.0, x / 255, 1.0); }; *r = t <= 66 ? 1 : c(329.698727446 * std::pow(t - 60, -0.1332047592)); *g = t <= 66 ? c(99.4708025861 * std::log(t) - 161.1195681661) : c(288.1221695283 * std::pow(t - 60, -0.0755148492)); *b = t >= 66 ? 1 : t <= 19 ? 0 : c(138.5177312231 * std::log(t - 10) - 305.0447927307); }
static double kelvin(double calidez) { return 6000 - calidez * 3400; }     // 6000 K casi blanco .. 2600 K vela
static bool gamma(double r, double g, double b) {
    Eqs d; if (!d) return false; XRRScreenResources *s = XRRGetScreenResourcesCurrent(d, DefaultRootWindow(d.d)); if (!s) return false; bool hecho = false;
    for (int i = 0; i < s->ncrtc; i++) { const int n = XRRGetCrtcGammaSize(d, s->crtcs[i]); XRRCrtcInfo *c = XRRGetCrtcInfo(d, s, s->crtcs[i]); const bool usa = c && c->noutput > 0; if (c) XRRFreeCrtcInfo(c); if (n < 2 || !usa) continue;
        XRRCrtcGamma *m = XRRAllocGamma(n); for (int j = 0; j < n; j++) { const double x = double(j) / (n - 1) * 65535; m->red[j] = ushort(x * r); m->green[j] = ushort(x * g); m->blue[j] = ushort(x * b); } XRRSetCrtcGamma(d, s->crtcs[i], m); XRRFreeGamma(m); hecho = true; }
    XRRFreeScreenResources(s); XFlush(d); return hecho;
}
static double azulActual() { // cuanto azul deja pasar ahora la pantalla: 1 = tono normal
    Eqs d; if (!d) return 1; XRRScreenResources *s = XRRGetScreenResourcesCurrent(d, DefaultRootWindow(d.d)); double r = 1; if (!s) return r;
    for (int i = 0; i < s->ncrtc; i++) if (XRRGetCrtcGammaSize(d, s->crtcs[i]) > 1) if (XRRCrtcGamma *m = XRRGetCrtcGamma(d, s->crtcs[i])) { const int k = m->size / 2; if (m->red[k]) { r = double(m->blue[k]) / m->red[k]; XRRFreeGamma(m); break; } XRRFreeGamma(m); }
    XRRFreeScreenResources(s); return r;
}
void Pantalla::aplicaGamma() { double r = 1, g = 1, b = 1; if (lec) rgbDe(kelvin(cal), &r, &g, &b); escribe(QString("gamma = %1 / %2 / %3").arg(r, 0, 'f', 2).arg(g, 0, 'f', 2).arg(b, 0, 'f', 2), [&] { if (!gamma(r, g, b)) Nucleo::uno()->avisa("Esta pantalla no permite cambiar el tono", true); }); Nucleo::uno()->recuerda("lectura.activo", lec); Nucleo::uno()->recuerda("lectura.calidez", cal); }
void Pantalla::ponLectura(bool v) { if (v == lec) return; lec = v; Q_EMIT cambia(); aplicaGamma(); }
void Pantalla::ponCalidez(double v) { v = qBound(0.0, v, 1.0); if (qAbs(v - cal) < .003) return; cal = v; Q_EMIT cambia(); if (!junta.isActive()) junta.start(); }
bool Pantalla::reaplica(bool apaga) { if (!Nucleo::uno()->recuerdo("lectura.activo", false).toBool()) return apaga ? gamma(1, 1, 1) : true; double r, g, b; rgbDe(kelvin(Nucleo::uno()->recuerdo("lectura.calidez", .45).toDouble()), &r, &g, &b); bool ok = true; escribe("gamma guardada", [&] { ok = gamma(r, g, b); }); return ok; }
// ---- resolucion y frecuencia
void Pantalla::relee() {
    const QString l = luz(); hayB = !l.isEmpty() || simula(); if (!l.isEmpty() && !enCurso && pide < 0 && !(ensayo() && !mods.isEmpty())) { const double m = num(l + "/max_brightness"); if (m > 0) br = num(l + "/brightness") / m; }
    if (!ensayo()) lec = azulActual() < .97; if (!cuenta) leeModos(); Q_EMIT cambia(); }
static double hzDe(const XRRModeInfo &m) { double v = m.vTotal; if (m.modeFlags & RR_DoubleScan) v *= 2; if (m.modeFlags & RR_Interlace) v /= 2; return m.hTotal && v > 0 ? std::round(double(m.dotClock) / (m.hTotal * v) * 100) / 100 : 0; }
void Pantalla::leeModos() {
    if (simula()) { if (!mods.isEmpty()) return; sal = "eDP-1"; modo = "1366x768"; hz = 60; mods = {QVariantMap{{"modo", "1366x768"}, {"hz", QVariantList{60.0, 40.0}}, {"mejor", true}}, QVariantMap{{"modo", "1280x720"}, {"hz", QVariantList{60.0}}}, QVariantMap{{"modo", "1024x768"}, {"hz", QVariantList{60.0}}}}; return; }
    Eqs d; if (!d) return; XRRScreenResources *s = XRRGetScreenResourcesCurrent(d, DefaultRootWindow(d.d)); if (!s) return; const RROutput prim = XRRGetOutputPrimary(d, DefaultRootWindow(d.d)); XRROutputInfo *o = nullptr;
    for (int v = 0; v < 2 && !o; v++) for (int i = 0; i < s->noutput && !o; i++) { if (!v && s->outputs[i] != prim) continue; XRROutputInfo *x = XRRGetOutputInfo(d, s, s->outputs[i]); if (x && x->connection == RR_Connected && x->crtc) o = x; else if (x) XRRFreeOutputInfo(x); }
    if (o) { sal = QString::fromUtf8(o->name); RRMode ac = 0; if (XRRCrtcInfo *c = XRRGetCrtcInfo(d, s, o->crtc)) { ac = c->mode; XRRFreeCrtcInfo(c); } QList<QPair<QString, QVariantList>> l; QString mej;
        for (int i = 0; i < o->nmode; i++) for (int j = 0; j < s->nmode; j++) if (s->modes[j].id == o->modes[i]) { const XRRModeInfo &m = s->modes[j]; if (m.modeFlags & RR_Interlace) continue; const QString n = QString("%1x%2").arg(m.width).arg(m.height); const double h = hzDe(m); if (i < o->npreferred) mej = n; if (m.id == ac) { modo = n; hz = h; } if (m.width < 800 || m.height < 600) continue;
            auto it = std::find_if(l.begin(), l.end(), [&](const auto &p) { return p.first == n; }); if (it == l.end()) l << qMakePair(n, QVariantList{h}); else { bool ya = false; for (const QVariant &q : std::as_const(it->second)) ya = ya || qAbs(q.toDouble() - h) < .2; if (!ya) it->second << h; } }
        mods.clear(); for (const auto &p : l) mods << QVariantMap{{"modo", p.first}, {"hz", p.second}, {"mejor", p.first == mej}}; XRRFreeOutputInfo(o); }
    XRRFreeScreenResources(s);
}
void Pantalla::pon(const QString &m, double h) { modo = m; hz = h; Q_EMIT cambia(); escribe(QString("xrandr: %1 a %2, %3 Hz").arg(sal, m).arg(h), [&] { corre("xrandr", {"--output", sal, "--mode", m, "--rate", QString::number(h, 'f', 2)}, [this](int c, const QString &) { if (c) { Nucleo::uno()->avisa("La pantalla no aceptó esa resolución", true); cuenta = 0; reloj.stop(); Q_EMIT cuentaCambia(); } leeModos(); Q_EMIT cambia(); }); }); }
void Pantalla::prueba(const QString &m, double h) { if (m == modo && qAbs(h - hz) < .1) return; if (!cuenta) { modoA = modo; hzA = hz; } cuenta = 15; reloj.start(); Q_EMIT cuentaCambia(); pon(m, h); }
void Pantalla::revierte() { if (!reloj.isActive()) return; reloj.stop(); cuenta = 0; Q_EMIT cuentaCambia(); pon(modoA, hzA); }
void Pantalla::conserva() { // se queda, y XFCE la repone al iniciar sesion: perfil «Default» completo, como lo escribe su propio programa
    if (!reloj.isActive()) return; reloj.stop(); cuenta = 0; Q_EMIT cuentaCambia(); QByteArray id = simula() ? QByteArray("edid-de-prueba") : QByteArray();
    if (!simula()) for (const QString &t : QDir("/sys/class/drm").entryList({"card*-" + sal})) { QFile f("/sys/class/drm/" + t + "/edid"); if (f.open(QIODevice::ReadOnly)) { const QByteArray e = f.read(128); if (e.size() == 128) id = QCryptographicHash::hash(e, QCryptographicHash::Sha1).toHex(); } }
    if (id.isEmpty()) { Nucleo::uno()->avisa("La resolución durará hasta cerrar la sesión"); return; }
    Xf *x = Xf::uno(); const QString c = "displays", b = "/Default/" + sal; x->pon(c, b, sal, "string"); x->pon(c, b + "/Active", true, "bool"); x->pon(c, b + "/EDID", QString::fromLatin1(id), "string"); x->pon(c, b + "/Resolution", modo, "string"); x->pon(c, b + "/RefreshRate", hz, "double");
    x->pon(c, b + "/Rotation", 0, "int"); x->pon(c, b + "/Reflection", "0", "string"); x->pon(c, b + "/Primary", true, "bool"); x->pon(c, b + "/Scale", 1.0, "double"); x->pon(c, b + "/Position/X", 0, "int"); x->pon(c, b + "/Position/Y", 0, "int");
}
