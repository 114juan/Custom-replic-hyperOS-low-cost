// Segundo límite de potencia (PL1 en MCHBAR+0x70A8) de Gemini Lake. Uso: limite-chip [milivatios entre 6000 y 9000]
// Sin argumento solo lee. Se niega a escribir si el equipo, la dirección o el valor actual no son los esperados.
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>
static int no(const char *m) { fprintf(stderr, "no toco nada: %s\n", m); return 1; }
static int lee(const char *r, void *b, size_t n, off_t o) { int f = open(r, O_RDONLY); if (f < 0) return 0; int k = pread(f, b, n, o) == (ssize_t)n; close(f); return k; }
int main(int c, char **v) {
    char placa[5] = {0}; uint32_t id = 0; uint64_t bar = 0;
    if (!lee("/sys/class/dmi/id/board_name", placa, 4, 0) || strcmp(placa, "84EC")) return no("no es la placa 84EC");
    if (!lee("/sys/bus/pci/devices/0000:00:00.1/config", &id, 4, 0) || id != 0x318C8086) return no("no es Gemini Lake");
    if (!lee("/sys/bus/pci/devices/0000:00:00.0/config", &bar, 8, 0x48) || bar != 0xFED10001) return no("dirección inesperada");
    long mw = c > 1 ? strtol(v[1], NULL, 10) : 0;
    if (c > 1 && (mw < 6000 || mw > 9000)) return no("fuera de 6000-9000 mW");
    int f = open("/dev/mem", (c > 1 ? O_RDWR : O_RDONLY) | O_SYNC | O_CLOEXEC); if (f < 0) { perror("/dev/mem"); return 1; }
    void *m = mmap(NULL, 4096, c > 1 ? PROT_READ | PROT_WRITE : PROT_READ, MAP_SHARED, f, 0xFED17000); if (m == MAP_FAILED) { perror("mmap"); return 1; }
    volatile uint32_t *pl1 = (volatile uint32_t *)((char *)m + 0xA8); uint32_t a = *pl1, w = a & 0x7FFF;
    if (c > 1) {
        if (a >> 31) return no("bloqueado");
        if (!(a & 0x8000) || w < 5 * 256 || w > 9 * 256 || (a >> 16) != 0xDD) { fprintf(stderr, "valor 0x%x\n", a); return no("valor actual inesperado"); }
        uint32_t n = (a & ~0x7FFFu) | (uint32_t)(mw * 256 / 1000);
        if (n != a) { *pl1 = n; usleep(1000); a = *pl1; if (a != n) return no("el chip no aceptó el valor"); }
    }
    printf("%u\n", (a & 0x7FFF) * 1000 / 256); return 0;
}
