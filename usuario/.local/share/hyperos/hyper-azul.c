// hyper-azul: cuenta al panel como esta el Bluetooth, una linea JSON por cambio. Quickshell solo mira si BlueZ existe al arrancar;
// esto se entera tambien cuando el servicio se enciende o se para mas tarde. En reposo no hace nada: espera avisos del bus.
//   {"hay":1,"on":1,"a":"/org/bluez/hci0","d":[{"r":"ruta","n":"Auriculares","i":"audio-headphones","c":1,"b":80}]}      b: -1 = no dice su bateria
// gcc -O2 -Wall hyper-azul.c -o hyper-azul -lsystemd
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/prctl.h>
#include <time.h>
#include <unistd.h>
#include <systemd/sd-bus.h>
#define BZ "org.bluez"
typedef struct { char ruta[128], n[200], i[48]; int c, par, b, disp; } D;
static sd_bus *bus; static long long pide; static char antes[8192];   // pide: cuando toca volver a mirar (0 = no hace falta)
static long long ms(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1000LL + t.tv_nsec / 1000000; }
static void pronto(int d) { long long q = ms() + d; if (!pide || q < pide) pide = q; }
static void texto(char *o, size_t z, const char *s) {   // para JSON
    size_t k = 0; for (; *s && k + 8 < z; s++) { unsigned char c = *s; if (c == '"' || c == '\\') { o[k++] = '\\'; o[k++] = c; } else if (c < 32) k += sprintf(o + k, "\\u%04x", c); else o[k++] = c; } o[k] = 0; }
static void di(const char *l) { if (!strcmp(l, antes)) return; snprintf(antes, sizeof antes, "%s", l); puts(l); if (fflush(stdout)) exit(0); }
static void mira(void) {
    sd_bus_message *m = NULL, *r = NULL; static D d[64]; int nd = 0, hay = 0, on = 0; char o[8192], ada[128] = "";
    // sin despertar el servicio: si la persona lo tiene parado, se queda parado
    if (sd_bus_message_new_method_call(bus, &m, BZ, "/", "org.freedesktop.DBus.ObjectManager", "GetManagedObjects") < 0) return;
    sd_bus_message_set_auto_start(m, 0); int e = sd_bus_call(bus, m, 2000000, NULL, &r); sd_bus_message_unref(m);
    if (e < 0) { di("{\"hay\":0,\"on\":0,\"d\":[]}"); return; }
    const char *ruta, *in, *k; sd_bus_message_enter_container(r, 'a', "{oa{sa{sv}}}");
    while (sd_bus_message_enter_container(r, 'e', "oa{sa{sv}}") > 0) {
        sd_bus_message_read(r, "o", &ruta); D x = { .b = -1 }; snprintf(x.ruta, sizeof x.ruta, "%s", ruta); sd_bus_message_enter_container(r, 'a', "{sa{sv}}");
        while (sd_bus_message_enter_container(r, 'e', "sa{sv}") > 0) {
            sd_bus_message_read(r, "s", &in); int ad = !strcmp(in, BZ ".Adapter1"), de = !strcmp(in, BZ ".Device1"), ba = !strcmp(in, BZ ".Battery1"); if (ad) { if (!hay) snprintf(ada, sizeof ada, "%s", ruta); hay = 1; } if (de) x.disp = 1;
            sd_bus_message_enter_container(r, 'a', "{sv}");
            while (sd_bus_message_enter_container(r, 'e', "sv") > 0) {
                sd_bus_message_read(r, "s", &k); int v = 0; const char *s = NULL; unsigned char y;
                if (ad && !strcmp(k, "Powered")) { sd_bus_message_read(r, "v", "b", &v); on |= v; }
                else if (de && !strcmp(k, "Connected")) { sd_bus_message_read(r, "v", "b", &v); x.c = v; }
                else if (de && !strcmp(k, "Paired")) { sd_bus_message_read(r, "v", "b", &v); x.par = v; }
                else if (de && !strcmp(k, "Alias")) { sd_bus_message_read(r, "v", "s", &s); if (s) texto(x.n, sizeof x.n, s); }
                else if (de && !strcmp(k, "Icon")) { sd_bus_message_read(r, "v", "s", &s); if (s) texto(x.i, sizeof x.i, s); }
                else if (ba && !strcmp(k, "Percentage")) { sd_bus_message_read(r, "v", "y", &y); x.b = y; }
                else sd_bus_message_skip(r, "v");
                sd_bus_message_exit_container(r); }
            sd_bus_message_exit_container(r); sd_bus_message_exit_container(r); }
        sd_bus_message_exit_container(r); sd_bus_message_exit_container(r); if (x.disp && (x.c || x.par) && nd < 24) d[nd++] = x; }
    sd_bus_message_unref(r); size_t k2 = snprintf(o, sizeof o, "{\"hay\":%d,\"on\":%d,\"a\":\"%s\",\"d\":[", hay, on, ada);
    for (int i = 0; i < nd; i++) k2 += snprintf(o + k2, sizeof o - k2, "%s{\"r\":\"%s\",\"n\":\"%s\",\"i\":\"%s\",\"c\":%d,\"b\":%d}", i ? "," : "", d[i].ruta, d[i].n, d[i].i, d[i].c, d[i].b);
    snprintf(o + k2, sizeof o - k2, "]}"); di(o); }
// mientras se buscan aparatos llegan avisos de senal sin parar: solo cuentan los datos que se ensenan
static int cambia(sd_bus_message *m, void *u, sd_bus_error *e) {
    const char *in, *k; (void)u; (void)e; if (sd_bus_message_read(m, "s", &in) < 0 || strncmp(in, BZ ".", 10)) return 0;
    if (sd_bus_message_enter_container(m, 'a', "{sv}") < 0) return 0;
    while (sd_bus_message_enter_container(m, 'e', "sv") > 0) { sd_bus_message_read(m, "s", &k); if (!strcmp(k, "Powered") || !strcmp(k, "Connected") || !strcmp(k, "Paired") || !strcmp(k, "Alias") || !strcmp(k, "Icon") || !strcmp(k, "Percentage")) pronto(40); sd_bus_message_skip(m, "v"); sd_bus_message_exit_container(m); }
    return 0; }
static int otro(sd_bus_message *m, void *u, sd_bus_error *e) { (void)m; (void)u; (void)e; pronto(60); return 0; }
int main(void) {
    prctl(PR_SET_PDEATHSIG, SIGTERM); signal(SIGPIPE, SIG_IGN); if (sd_bus_open_system(&bus) < 0) return 1;
    sd_bus_add_match(bus, NULL, "type='signal',sender='org.freedesktop.DBus',member='NameOwnerChanged',arg0='" BZ "'", otro, NULL);
    sd_bus_match_signal(bus, NULL, BZ, NULL, "org.freedesktop.DBus.Properties", "PropertiesChanged", cambia, NULL);
    sd_bus_match_signal(bus, NULL, BZ, NULL, "org.freedesktop.DBus.ObjectManager", "InterfacesAdded", otro, NULL);
    sd_bus_match_signal(bus, NULL, BZ, NULL, "org.freedesktop.DBus.ObjectManager", "InterfacesRemoved", otro, NULL);
    pronto(0);
    for (;;) { int n; while ((n = sd_bus_process(bus, NULL)) > 0); if (n < 0) return 1; if (pide && ms() >= pide) { pide = 0; mira(); continue; }
        struct pollfd p[2] = { { sd_bus_get_fd(bus), sd_bus_get_events(bus), 0 }, { 1, 0, 0 } }; long long q = pide ? pide - ms() : -1; poll(p, 2, q < 0 && pide ? 0 : (int)q); if (p[1].revents & (POLLERR | POLLHUP)) return 0; }
}
