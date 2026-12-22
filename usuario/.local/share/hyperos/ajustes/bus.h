// D-Bus con GIO: llamadas sin esperar, señales y conversion a tipos de Qt
#pragma once
#include <gio/gio.h>
#include <QString>
#include <QVariant>
#include <functional>
namespace bus {
struct Fallo { QString nombre, texto; explicit operator bool() const { return !nombre.isEmpty() || !texto.isEmpty(); } };
using Fin = std::function<void(GVariant *r, const Fallo &f)>;                // r es prestado
GDBusConnection *sistema(); GDBusConnection *sesion();
void llama(GDBusConnection *c, const char *quien, const QString &objeto, const char *interfaz, const char *metodo, GVariant *args, Fin fin = {}, int ms = 25000, bool conPermiso = false);
void pon(GDBusConnection *c, const char *quien, const QString &objeto, const char *interfaz, const char *prop, GVariant *v, Fin fin = {});
using Senal = std::function<void(const QString &objeto, const QString &interfaz, const QString &nombre, GVariant *datos)>;
guint escucha(GDBusConnection *c, const char *quien, const char *interfaz, const char *nombre, const char *objeto, Senal f); void calla(GDBusConnection *c, guint &id);
QVariant qv(GVariant *v);                                                      // a{sv} -> mapa, ay -> bytes, as/ao -> lista de textos
bool esta(GDBusConnection *c, const char *quien);
}
