// hyper-lanza: abre programas en nombre del panel. Copiarse a si mismo le cuesta al panel (1 GB) un cuadro; a este, nada.
// Lee ordenes por la entrada: carpeta 0x1f orden 0x1f argumento ... 0x1e. La carpeta puede ir vacia. Acaba al cerrarse la entrada.
// Compilar: gcc -O2 -o hyper-lanza hyper-lanza.c
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static void abre(char *s, size_t n) {
    char *a[512]; int c = 0; char *carpeta = s;
    s[n] = 0;
    for (char *p = s; (p = memchr(p, 0x1f, s + n - p)) && c < 511; ) { *p++ = 0; a[c++] = p; }
    a[c] = NULL;
    if (!c || !*a[0]) return;
    pid_t h = fork();
    if (h < 0) { perror("hyper-lanza"); return; }
    if (h) return;
    signal(SIGCHLD, SIG_DFL); signal(SIGPIPE, SIG_DFL); setsid();
    int f = open("/dev/null", O_RDWR); if (f >= 0) { dup2(f, 0); dup2(f, 1); if (f > 2) close(f); }
    if (*carpeta && chdir(carpeta)) { /* si no existe, se queda en la de siempre */ }
    execvp(a[0], a);
    fprintf(stderr, "hyper-lanza: %s: %s\n", a[0], strerror(errno)); _exit(127);
}

int main(void) {
    size_t cabe = 1 << 16, hay = 0; char *b = malloc(cabe + 1); if (!b) return 1;
    signal(SIGCHLD, SIG_IGN);   // los hijos se recogen solos
    for (;;) {
        if (hay == cabe) { char *q = realloc(b, (cabe *= 2) + 1); if (!q) return 1; b = q; }
        ssize_t r = read(0, b + hay, cabe - hay);
        if (r < 0 && errno == EINTR) continue;
        if (r <= 0) return 0;
        hay += r; char *i = b, *f;
        while ((f = memchr(i, 0x1e, b + hay - i))) { abre(i, f - i); i = f + 1; }
        hay -= i - b; memmove(b, i, hay);
    }
}
