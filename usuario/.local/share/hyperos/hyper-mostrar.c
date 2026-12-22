/* Atiende «mostrar en carpeta» (org.freedesktop.FileManager1) de Chrome, Firefox y demas, y lo pasa al gestor de archivos propio.
   Compilar: gcc -O2 -o hyper-mostrar hyper-mostrar.c $(pkg-config --cflags --libs gio-2.0) */
#include <gio/gio.h>
#include <string.h>
static const char XML[] = "<node><interface name='org.freedesktop.FileManager1'>"
  "<method name='ShowFolders'><arg type='as' name='URIs' direction='in'/><arg type='s' name='StartupId' direction='in'/></method>"
  "<method name='ShowItems'><arg type='as' name='URIs' direction='in'/><arg type='s' name='StartupId' direction='in'/></method>"
  "<method name='ShowItemProperties'><arg type='as' name='URIs' direction='in'/><arg type='s' name='StartupId' direction='in'/></method></interface></node>";
static void llama(GDBusConnection *c, const char *r, const char *o, const char *i, const char *m, GVariant *p, GDBusMethodInvocation *inv, gpointer u) {
  GVariantIter *it; const char *s, *id; GVariantBuilder b; int n = 0;
  g_variant_builder_init(&b, G_VARIANT_TYPE("as")); g_variant_get(p, "(as&s)", &it, &id);
  while (n < 5 && g_variant_iter_next(it, "&s", &s)) {
    GFile *f = g_file_new_for_uri(s); char *ruta = g_file_get_path(f);
    if (ruta && g_utf8_validate(ruta, -1, NULL)) { char *t = g_strconcat(strcmp(m, "ShowFolders") ? "sel:" : "", ruta, NULL); g_variant_builder_add(&b, "s", t); g_free(t); n++; }
    g_free(ruta); g_object_unref(f);
  }
  g_variant_iter_free(it);
  if (n) g_dbus_connection_call(c, "org.hyperos.Archivos", "/org/hyperos/Archivos", "org.hyperos.Archivos", "Abre", g_variant_new("(as)", &b), NULL, G_DBUS_CALL_FLAGS_NONE, 20000, NULL, NULL, NULL);
  else g_variant_builder_clear(&b);
  g_dbus_method_invocation_return_value(inv, NULL);
}
static GDBusNodeInfo *nodo; static const GDBusInterfaceVTable t = {llama, NULL, NULL, {0}};
static void bus(GDBusConnection *c, const char *n, gpointer u) { g_dbus_connection_register_object(c, "/org/freedesktop/FileManager1", nodo->interfaces[0], &t, NULL, NULL, NULL); }
int main(void) {
  nodo = g_dbus_node_info_new_for_xml(XML, NULL);
  g_bus_own_name(G_BUS_TYPE_SESSION, "org.freedesktop.FileManager1", G_BUS_NAME_OWNER_FLAGS_REPLACE, bus, NULL, NULL, NULL, NULL);
  g_main_loop_run(g_main_loop_new(NULL, FALSE)); return 0;
}
