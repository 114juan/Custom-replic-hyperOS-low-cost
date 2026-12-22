/* agentes-suave: aparta el trabajo pesado que lanzan los agentes (claude, codex) a un grupo con poco peso (agentes.slice),
   para que Chrome y el escritorio tengan preferencia. Si nadie más quiere el procesador, los agentes lo usan entero.
   No basta con bajar la prioridad (nice): Chrome vive en otro grupo de systemd y ahí solo cuenta el peso del grupo.
   Mueve: herramientas de compilar y cualquier programa que ya haya gastado 0,7 s de procesador. Nunca: el propio agente, las consolas ni el escritorio.
   Uso: agentes-suave [-v] [-1]     (-v cuenta lo que mueve, -1 una sola vuelta)
   Compilar: gcc -O2 -Wall -Wextra -o ~/.local/bin/agentes-suave agentes-suave.c $(pkg-config --cflags --libs libsystemd) */
#include <ctype.h>
#include <dirent.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <systemd/sd-bus.h>
#include <unistd.h>
#define MAX 4096
typedef struct { int pid, pp; long cpu; char n[20]; } P;
static P t[MAX]; static int nt; static sd_bus *bus; static int cuenta;
static const char *AGENTE[] = {"claude", "codex", 0};
static const char *QUIETO[] = {"claude", "codex", "bash", "sh", "dash", "zsh", "fish", "setsid", "env", "sudo", "tmux: server", "systemd", "systemd-run", "dbus-daemon", "dbus-broker",
    "quickshell", "picom", "Xorg", "teclas-raton", "avisa-agentes", "agentes-suave", "bateria-vigila", "warp", 0};
static const char *FAMILIA[] = {"hyper", "xf", "Thunar", "pipewire", "wireplumber", 0};      /* por cómo empieza el nombre */
static const char *PESADO[] = {"ninja", "make", "gmake", "cmake", "meson", "cargo", "rustc", "gcc", "g++", "cc1", "cc1plus", "ld", "clang", "clang++", "go", "makepkg",
    "node", "npm", "pnpm", "yarn", "bun", "turbo", "vitest", "tsc", "esbuild", "qmake6", "moc", 0};
static const char *ESCRITORIO[] = {"quickshell", "picom", "hyper-ventanas", "chrome", "xfwm4", 0};
static int en(const char **l, const char *n) { for (; *l; l++) if (!strcmp(*l, n)) return 1; return 0; }
static int empieza(const char **l, const char *n) { for (; *l; l++) if (!strncmp(*l, n, strlen(*l))) return 1; return 0; }
static int lee(const char *ruta, char *b, int n) { int f = open(ruta, O_RDONLY | O_CLOEXEC), r = 0, k; if (f < 0) return -1; while (r < n - 1 && (k = read(f, b + r, n - 1 - r)) > 0) r += k; close(f); b[r] = 0; return r; }
static int de(int pid) { int a = 0, z = nt - 1; while (a <= z) { int m = (a + z) / 2; if (t[m].pid == pid) return m; if (t[m].pid < pid) a = m + 1; else z = m - 1; } return -1; }
static int orden(const void *a, const void *b) { return ((const P *)a)->pid - ((const P *)b)->pid; }
static void foto(void) {
    DIR *d = opendir("/proc"); struct dirent *e; nt = 0; if (!d) return;
    while ((e = readdir(d)) && nt < MAX) {
        if (!isdigit((unsigned char)e->d_name[0])) continue;
        char r[64], b[600]; snprintf(r, sizeof r, "/proc/%.20s/stat", e->d_name); if (lee(r, b, sizeof b) <= 0) continue;
        char *a = strchr(b, '('), *z = strrchr(b, ')'); unsigned long u, s; P *p = &t[nt]; if (!a || !z) continue;
        if (sscanf(z + 1, " %*c %d %*d %*d %*d %*d %*u %*u %*u %*u %*u %lu %lu", &p->pp, &u, &s) != 3) continue;
        *z = 0; snprintf(p->n, sizeof p->n, "%.19s", a + 1); p->pid = atoi(e->d_name); p->cpu = u + s; nt++;
    }
    closedir(d); qsort(t, nt, sizeof *t, orden);
}
static int agente(int i) { for (int n = 0; n < 40 && (i = de(t[i].pp)) >= 0; n++) if (en(AGENTE, t[i].n)) return 1; return 0; }
static int grupo(int pid) { char r[64], b[512]; snprintf(r, sizeof r, "/proc/%d/cgroup", pid); return lee(r, b, sizeof b) > 0 && strstr(b, "/agentes.slice/"); }
static int mio(int pid) { char r[64]; struct stat s; snprintf(r, sizeof r, "/proc/%d", pid); return !stat(r, &s) && s.st_uid == getuid(); }
/* Un Chrome de pruebas lleva su propio perfil (--user-data-dir); el de la persona, no */
static int chrome_de_pruebas(int i) {
    for (int j; (j = de(t[i].pp)) >= 0 && !strcmp(t[j].n, "chrome"); ) i = j;
    char r[64], b[8192]; snprintf(r, sizeof r, "/proc/%d/cmdline", t[i].pid); int n = lee(r, b, sizeof b); for (int k = 0; k < n; k++) if (!b[k]) b[k] = ' ';
    return n > 0 && strstr(b, "--user-data-dir=");
}
static int mueve(int *p, int n, const char *slice, const char *prefijo) {
    char u[80]; sd_bus_message *m = NULL; sd_bus_error e = SD_BUS_ERROR_NULL; int r;
    snprintf(u, sizeof u, "%s-%d-%d.scope", prefijo, getpid(), ++cuenta);
    if ((r = sd_bus_message_new_method_call(bus, &m, "org.freedesktop.systemd1", "/org/freedesktop/systemd1", "org.freedesktop.systemd1.Manager", "StartTransientUnit")) < 0) return r;
    sd_bus_message_append(m, "ss", u, "fail"); sd_bus_message_open_container(m, 'a', "(sv)");
    sd_bus_message_append(m, "(sv)", "Slice", "s", slice); sd_bus_message_append(m, "(sv)", "CollectMode", "s", "inactive-or-failed");
    sd_bus_message_open_container(m, 'r', "sv"); sd_bus_message_append(m, "s", "PIDs"); sd_bus_message_open_container(m, 'v', "au"); sd_bus_message_append_array(m, 'u', p, n * sizeof *p);
    sd_bus_message_close_container(m); sd_bus_message_close_container(m); sd_bus_message_close_container(m); sd_bus_message_append(m, "a(sa(sv))", 0);
    r = sd_bus_call(bus, m, 5000000, &e, NULL); if (r < 0) fprintf(stderr, "no se pudo mover: %s\n", e.message ? e.message : strerror(-r));
    sd_bus_error_free(&e); sd_bus_message_unref(m); return r;
}
int main(int c, char **v) {
    int cuento = 0, una = 0; for (int i = 1; i < c; i++) { cuento |= !strcmp(v[i], "-v"); una |= !strcmp(v[i], "-1"); }
    setvbuf(stdout, NULL, _IOLBF, 0); if (sd_bus_open_user(&bus) < 0) { fputs("sin conexión con systemd\n", stderr); return 1; }
    const long tope = sysconf(_SC_CLK_TCK) * 7 / 10;
    for (unsigned vuelta = 0;; vuelta++) {
        int p[256], n = 0, q[64], nq = 0; foto();
        for (int i = 0; i < nt; i++) {
            const char *s = t[i].n; int a;
            if (vuelta % 8 == 0 && nq < 64 && en(ESCRITORIO, s) && grupo(t[i].pid) && !agente(i) && (strcmp(s, "chrome") || !chrome_de_pruebas(i))) q[nq++] = t[i].pid;   /* el escritorio nunca se queda aquí */
            if (n >= 256 || !(en(PESADO, s) || t[i].cpu >= tope) || en(QUIETO, s) || empieza(FAMILIA, s)) continue;
            a = agente(i); if (!a || !mio(t[i].pid) || grupo(t[i].pid) || (!strcmp(s, "chrome") && !chrome_de_pruebas(i))) continue;
            p[n++] = t[i].pid; if (cuento) printf("aparto %s (%d)\n", s, t[i].pid);
        }
        int r = 0; if (n) r = mueve(p, n, "agentes.slice", "agente"); 
        if (nq) { r = mueve(q, nq, "app.slice", "escritorio"); printf("devuelvo %d programas del escritorio a su sitio\n", nq); }
        if (r == -ENOTCONN || r == -ECONNRESET) return 1;      /* systemd lo vuelve a arrancar */
        if (una) return r < 0;
        sleep(2);
    }
}
