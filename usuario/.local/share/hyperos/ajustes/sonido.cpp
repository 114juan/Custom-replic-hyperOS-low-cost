#include "sonido.h"
#include "nucleo.h"
#include <algorithm>
#include <cmath>
Sonido *Sonido::uno() { static auto *s = new Sonido; return s; }
Sonido::Sonido() { pronto.setSingleShot(true); pronto.setInterval(60); connect(&pronto, &QTimer::timeout, this, &Sonido::pide); }
static void alEstado(pa_context *c, void *d) { static_cast<Sonido *>(d)->estado(c); }
void Sonido::mira(bool v) {
    if (simula()) { if (v) inventa(); return; }
    if (v && !cx) { falla = false; ml = pa_glib_mainloop_new(nullptr); pa_proplist *p = pa_proplist_new(); pa_proplist_sets(p, PA_PROP_APPLICATION_NAME, "Ajustes"); pa_proplist_sets(p, PA_PROP_APPLICATION_ID, "hyper-ajustes"); cx = pa_context_new_with_proplist(pa_glib_mainloop_get_api(ml), "Ajustes", p); pa_proplist_free(p);
        pa_context_set_state_callback(cx, alEstado, this); if (pa_context_connect(cx, nullptr, PA_CONTEXT_NOAUTOSPAWN, nullptr) < 0) { falla = true; Q_EMIT cambia(); } }
    else if (!v && cx) { pronto.stop(); pa_context_set_state_callback(cx, nullptr, nullptr); pa_context_set_subscribe_callback(cx, nullptr, nullptr); pa_context_disconnect(cx); pa_context_unref(cx); cx = nullptr; pa_glib_mainloop_free(ml); ml = nullptr; listo = false; }
}
void Sonido::estado(pa_context *c) {
    const auto e = pa_context_get_state(c); if (e == PA_CONTEXT_FAILED) { falla = true; Q_EMIT cambia(); return; } if (e != PA_CONTEXT_READY) return;
    pa_context_set_subscribe_callback(c, [](pa_context *, pa_subscription_event_type_t, uint32_t, void *d) { static_cast<Sonido *>(d)->suceso(); }, this);
    if (auto *o = pa_context_subscribe(c, pa_subscription_mask_t(PA_SUBSCRIPTION_MASK_SINK | PA_SUBSCRIPTION_MASK_SOURCE | PA_SUBSCRIPTION_MASK_SINK_INPUT | PA_SUBSCRIPTION_MASK_SERVER), nullptr, nullptr)) pa_operation_unref(o); pide();
}
static QString q(const char *s) { return QString::fromUtf8(s ? s : ""); }
void Sonido::pide() { // cuatro preguntas; la ultima junta todo
    if (!cx || pa_context_get_state(cx) != PA_CONTEXT_READY) return; s2.clear(); e2.clear(); a2.clear(); auto fin = [](pa_operation *o) { if (o) pa_operation_unref(o); };
    fin(pa_context_get_server_info(cx, [](pa_context *, const pa_server_info *i, void *d) { auto *y = static_cast<Sonido *>(d); if (i) { y->defS = q(i->default_sink_name); y->defE = q(i->default_source_name); } }, this));
    fin(pa_context_get_sink_info_list(cx, [](pa_context *, const pa_sink_info *i, int f, void *d) { if (!f && i) static_cast<Sonido *>(d)->s2 << Uno{i->index, q(i->name), q(i->description), i->active_port ? q(i->active_port->description) : QString(), {}, i->volume, i->mute != 0, false, i->volume.channels}; }, this));
    fin(pa_context_get_source_info_list(cx, [](pa_context *, const pa_source_info *i, int f, void *d) { if (!f && i && i->monitor_of_sink == PA_INVALID_INDEX) static_cast<Sonido *>(d)->e2 << Uno{i->index, q(i->name), q(i->description), i->active_port ? q(i->active_port->description) : QString(), {}, i->volume, i->mute != 0, false, i->volume.channels}; }, this));
    fin(pa_context_get_sink_input_info_list(cx, [](pa_context *, const pa_sink_input_info *i, int f, void *d) { auto *y = static_cast<Sonido *>(d); if (f) { y->junta(); return; } if (!i || !i->has_volume) return; const QString n = q(pa_proplist_gets(i->proplist, PA_PROP_APPLICATION_NAME)), r = q(pa_proplist_gets(i->proplist, PA_PROP_MEDIA_ROLE)); if (r == "event") return;
        y->a2 << Uno{i->index, n.isEmpty() ? q(i->name) : n, q(i->name), {}, q(pa_proplist_gets(i->proplist, PA_PROP_APPLICATION_ICON_NAME)), i->volume, i->mute != 0, false, i->volume.channels}; }, this));
}
static QVariantMap mapa(const Sonido::Uno &u, const QString &def) { const double v = double(pa_cvolume_max(&u.v)) / PA_VOLUME_NORM; return {{"i", u.i}, {"nombre", u.nombre}, {"desc", u.desc}, {"puerto", u.puerto}, {"icono", u.icono}, {"vol", std::round(v * 100) / 100}, {"mudo", u.mudo}, {"def", u.nombre == def}}; }
void Sonido::junta() {
    s = s2; e = e2; a = a2; sal.clear(); ent.clear(); aps.clear(); sA.clear(); eA.clear();
    for (const Uno &u : s) { const QVariantMap m = mapa(u, defS); sal << m; if (u.nombre == defS) sA = m; } for (const Uno &u : e) { const QVariantMap m = mapa(u, defE); ent << m; if (u.nombre == defE) eA = m; } for (const Uno &u : a) aps << mapa(u, {});
    listo = true; falla = false; Q_EMIT cambia();
}
void Sonido::volumen(const QString &que, uint i, double v) {
    v = qBound(0.0, v, 1.0); for (Uno &u : de(que)) if (u.i == i) { pa_cvolume c = u.v; if (!pa_cvolume_valid(&c)) return; const pa_volume_t p = pa_volume_t(v * PA_VOLUME_NORM); if (pa_cvolume_max(&c) == PA_VOLUME_MUTED) pa_cvolume_set(&c, c.channels, p); else pa_cvolume_scale(&c, p); u.v = c;
        if (ensayo()) { anota("sonido: volumen de " + que + " «" + u.desc + "» = " + QString::number(qRound(v * 100)) + " %"); if (simula()) { s2 = s; e2 = e; a2 = a; junta(); } return; }
        pa_operation *o = que == "salida" ? pa_context_set_sink_volume_by_index(cx, i, &c, nullptr, nullptr) : que == "entrada" ? pa_context_set_source_volume_by_index(cx, i, &c, nullptr, nullptr) : pa_context_set_sink_input_volume(cx, i, &c, nullptr, nullptr); if (o) pa_operation_unref(o); return; }
}
void Sonido::silencio(const QString &que, uint i, bool v) {
    for (Uno &u : de(que)) if (u.i == i) { u.mudo = v; if (ensayo()) { anota("sonido: " + que + " «" + u.desc + (v ? "» en silencio" : "» con sonido")); if (simula()) { s2 = s; e2 = e; a2 = a; junta(); } return; }
        pa_operation *o = que == "salida" ? pa_context_set_sink_mute_by_index(cx, i, v, nullptr, nullptr) : que == "entrada" ? pa_context_set_source_mute_by_index(cx, i, v, nullptr, nullptr) : pa_context_set_sink_input_mute(cx, i, v, nullptr, nullptr); if (o) pa_operation_unref(o); return; }
}
void Sonido::elige(const QString &que, const QString &n) {
    if (ensayo()) { anota("sonido: usar para " + que + " «" + n + "»"); if (simula()) { (que == "salida" ? defS : defE) = n; s2 = s; e2 = e; a2 = a; junta(); } return; } if (!cx) return;
    const QByteArray b = n.toUtf8(); pa_operation *o = que == "salida" ? pa_context_set_default_sink(cx, b.constData(), nullptr, nullptr) : pa_context_set_default_source(cx, b.constData(), nullptr, nullptr); if (o) pa_operation_unref(o);
    if (que == "salida") for (const Uno &u : a) if (auto *m = pa_context_move_sink_input_by_name(cx, u.i, b.constData(), nullptr, nullptr)) pa_operation_unref(m);   // lo que ya suena se va con el
}
void Sonido::inventa() {
    if (listo) return; auto u = [](uint i, const char *n, const char *d, const char *p, double v, bool m) { Uno x{i, n, QString::fromUtf8(d), QString::fromUtf8(p), {}, {}, m, false, 2}; pa_cvolume_init(&x.v); pa_cvolume_set(&x.v, 2, pa_volume_t(v * PA_VOLUME_NORM)); return x; };
    s2 = {u(1, "s1", "Altavoces internos", "Altavoces", .62, false), u(2, "s2", "Auriculares de prueba", "Auriculares", .4, false)}; e2 = {u(3, "e1", "Micrófono interno", "Micrófono", .75, false)}; a2 = {u(4, "Navegador de prueba", "Un vídeo", "", .9, false), u(5, "Reproductor de prueba", "Una canción", "", .5, true)}; defS = "s1"; defE = "e1"; junta();
}
