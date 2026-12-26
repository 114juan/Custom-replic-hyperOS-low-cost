// fija.so: el programa que la cargue no se va a la memoria de intercambio ni relee su codigo del disco.
// Asi la primera animacion tras un rato sin uso sale igual de rapida que las demas, aunque otros programas llenen la memoria.
// Solo fija lo que se usa (ONFAULT). No pasa a los programas que se abran desde el: borra LD_PRELOAD y el bloqueo no se hereda.
// Uso: LD_PRELOAD=.../fija.so programa. Necesita permiso (limite memlock); sin el, no hace nada.
#define _GNU_SOURCE
#include <string.h>
#include <unistd.h>
#include <sys/mman.h>
#include <sys/resource.h>
__attribute__((constructor)) static void fija(void) {
    for (char **e = environ, **d = environ; e; e++) { if (!*e || strncmp(*e, "LD_PRELOAD=", 11)) *d++ = *e; if (!*e) break; }   // a mano: algun programa trae su propio unsetenv
    struct rlimit l; if (getrlimit(RLIMIT_MEMLOCK, &l)) return;
    if (l.rlim_cur != RLIM_INFINITY) { l.rlim_cur = l.rlim_max; if (l.rlim_max != RLIM_INFINITY) return; if (setrlimit(RLIMIT_MEMLOCK, &l)) return; }   // con un tope, reservar memoria podria fallar: mejor nada
    mlockall(MCL_CURRENT | MCL_FUTURE | MCL_ONFAULT);
}
