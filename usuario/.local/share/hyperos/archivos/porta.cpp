#include "porta.h"
#include <QElapsedTimer>
#include <QUrl>
#include <cstdlib>
#include <poll.h>
#include <sys/eventfd.h>
#include <unistd.h>
#include <xcb/xcb.h>
#include <xcb/xfixes.h>
Porta::Porta(QObject *p) : QThread(p), ojo(eventfd(0, EFD_CLOEXEC | EFD_NONBLOCK)) { setObjectName("portapapeles"); }
static void toca(int f) { const quint64 u = 1; [[maybe_unused]] auto n = write(f, &u, 8); }
Porta::~Porta() { fin = true; toca(ojo); wait(); close(ojo); }
void Porta::pideImagen() { quiere = true; toca(ojo); }
namespace {
struct Lector {
    xcb_connection_t *c; xcb_window_t w = 0; int ojo; std::atomic<bool> &fin; int base = -1, vez = 0; bool cambio = false; xcb_atom_t clip = 0, targets = 0, incr = 0, props[8] = {};
    xcb_atom_t atomo(const char *n) { auto *r = xcb_intern_atom_reply(c, xcb_intern_atom(c, 0, strlen(n), n), nullptr); const xcb_atom_t a = r ? r->atom : 0; free(r); return a; }
    QByteArray nombre(xcb_atom_t a) { auto *r = xcb_get_atom_name_reply(c, xcb_get_atom_name(c, a), nullptr); QByteArray n = r ? QByteArray(xcb_get_atom_name_name(r), xcb_get_atom_name_name_length(r)) : QByteArray(); free(r); return n; }
    bool abre() {
        if (xcb_connection_has_error(c)) return false; auto *s = xcb_setup_roots_iterator(xcb_get_setup(c)).data; w = xcb_generate_id(c); const uint32_t v[] = {XCB_EVENT_MASK_PROPERTY_CHANGE};
        xcb_create_window(c, XCB_COPY_FROM_PARENT, w, s->root, -9, -9, 1, 1, 0, XCB_WINDOW_CLASS_INPUT_OUTPUT, s->root_visual, XCB_CW_EVENT_MASK, v); clip = atomo("CLIPBOARD"); targets = atomo("TARGETS"); incr = atomo("INCR");
        for (int i = 0; i < 8; i++) props[i] = atomo(("HYPER_PEGA_" + QByteArray::number(i)).constData());
        const auto *x = xcb_get_extension_data(c, &xcb_xfixes_id); if (!x || !x->present) return false; base = x->first_event; free(xcb_xfixes_query_version_reply(c, xcb_xfixes_query_version(c, 5, 0), nullptr));
        xcb_xfixes_select_selection_input(c, w, clip, XCB_XFIXES_SELECTION_EVENT_MASK_SET_SELECTION_OWNER | XCB_XFIXES_SELECTION_EVENT_MASK_SELECTION_WINDOW_DESTROY | XCB_XFIXES_SELECTION_EVENT_MASK_SELECTION_CLIENT_CLOSE); return xcb_flush(c) > 0;
    }
    xcb_generic_event_t *espera(int ms) { // siguiente aviso, o nada si se acaba el tiempo o hay que parar
        for (;;) { if (auto *e = xcb_poll_for_event(c)) { if ((e->response_type & 0x7f) == base + XCB_XFIXES_SELECTION_NOTIFY) cambio = true; return e; }
            if (fin || xcb_connection_has_error(c)) return nullptr; pollfd p[2] = {{xcb_get_file_descriptor(c), POLLIN, 0}, {ojo, POLLIN, 0}}; const int n = poll(p, 2, ms); if (n <= 0) return nullptr;
            if (p[1].revents) { quint64 u; [[maybe_unused]] auto k = read(ojo, &u, 8); if (fin || ms < 0) return nullptr; } }
    }
    QByteArray valor(xcb_atom_t p, xcb_atom_t *tipo) { auto *r = xcb_get_property_reply(c, xcb_get_property(c, 1, w, p, XCB_ATOM_ANY, 0, 0x1fffffff), nullptr); QByteArray b; *tipo = r ? r->type : 0; if (r) b = QByteArray(static_cast<char *>(xcb_get_property_value(r)), xcb_get_property_value_length(r)); free(r); return b; }
    bool pide(xcb_atom_t t, QByteArray *d, int ms) { // falso: no contesto a tiempo, o cambio el dueño mientras tanto
        d->clear(); const xcb_atom_t p = props[vez++ & 7]; xcb_delete_property(c, w, p); xcb_convert_selection(c, w, clip, t, p, XCB_CURRENT_TIME); xcb_flush(c); bool trozos = false; QElapsedTimer r; r.start();
        while (!cambio && !fin) {
            const int q = ms - int(r.elapsed()); if (q <= 0) return false; auto *e = espera(q); if (!e) { if (fin || r.elapsed() >= ms || xcb_connection_has_error(c)) return false; continue; } const int k = e->response_type & 0x7f; bool listo = false;
            if (!trozos && k == XCB_SELECTION_NOTIFY) { auto *s = reinterpret_cast<xcb_selection_notify_event_t *>(e); if (s->target == t && (s->property == p || !s->property)) { if (!s->property) listo = true; else { xcb_atom_t ti; *d = valor(p, &ti); if (ti == incr) { trozos = true; d->clear(); xcb_flush(c); r.restart(); } else listo = true; } } }
            else if (trozos && k == XCB_PROPERTY_NOTIFY) { auto *s = reinterpret_cast<xcb_property_notify_event_t *>(e); if (s->atom == p && s->state == XCB_PROPERTY_NEW_VALUE) { xcb_atom_t ti; const QByteArray b = valor(p, &ti); xcb_flush(c); r.restart(); if (b.isEmpty()) listo = true; else if (d->size() + b.size() > 256 << 20) { free(e); return false; } else *d += b; } }
            free(e); if (listo) return true;
        } return false;
    }
};
}
void Porta::run() {
    Lector l{xcb_connect(nullptr, nullptr), 0, ojo, fin}; if (!l.abre()) { xcb_disconnect(l.c); return; } l.cambio = true; int fallos = 0; QList<QByteArray> hay;
    const xcb_atom_t gnome = l.atomo("x-special/gnome-copied-files"), lista = l.atomo("text/uri-list"), kde = l.atomo("application/x-kde-cutselection"); static const char *const im[][2] = {{"image/png", "png"}, {"image/jpeg", "jpg"}, {"image/webp", "webp"}, {"image/bmp", "bmp"}};
    while (!fin && !xcb_connection_has_error(l.c)) {
        if (l.cambio) {
            l.cambio = false; hay.clear(); QStringList r; bool cortar = false, foto = false, bien = true; auto *o = xcb_get_selection_owner_reply(l.c, xcb_get_selection_owner(l.c, l.clip), nullptr); const bool alguien = o && o->owner; free(o);
            if (alguien) { QByteArray d; bien = l.pide(l.targets, &d, 2500); QList<xcb_atom_t> t(d.size() / 4); memcpy(t.data(), d.constData(), t.size() * 4);
                if (bien && t.contains(gnome)) { bien = l.pide(gnome, &d, 2500); const auto g = d.split('\n'); cortar = g.value(0).trimmed() == "cut"; for (int i = 1; i < g.size(); i++) { const QUrl u = QUrl::fromEncoded(g[i].trimmed()); if (u.isLocalFile()) r << u.toLocalFile(); } }
                if (bien && r.isEmpty() && t.contains(lista)) { bien = l.pide(lista, &d, 2500); for (const QByteArray &x : d.split('\n')) { if (x.startsWith('#')) continue; const QUrl u = QUrl::fromEncoded(x.trimmed()); if (u.isLocalFile()) r << u.toLocalFile(); } cortar = false; if (bien && t.contains(kde)) { bien = l.pide(kde, &d, 2500); cortar = d.startsWith('1'); } }
                if (bien && r.isEmpty()) for (const auto &x : im) if (t.contains(l.atomo(x[0]))) { hay << x[0]; foto = true; } }
            if (l.cambio) continue; if (!bien && ++fallos < 3) { l.cambio = true; for (int i = 0; i < 10 && !fin; i++) msleep(50); continue; } // dueño lento: otra oportunidad
            fallos = 0; Q_EMIT leido(r, cortar, foto, bien); continue; }
        if (quiere.exchange(false)) { QByteArray d; QString e; for (const auto &x : im) if (hay.contains(x[0])) { if (l.pide(l.atomo(x[0]), &d, 8000)) e = x[1]; else d.clear(); break; } Q_EMIT imagen(d, e); continue; }
        free(l.espera(-1));
    }
    xcb_disconnect(l.c);
}
