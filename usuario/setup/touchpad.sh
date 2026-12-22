#!/bin/bash
# Mide si el touchpad envía señales sin tocarlo, reinicia su controlador y vuelve a medir.
# No guarda ningún cambio: al reiniciar el equipo todo queda como estaba.
set -euo pipefail
[ "$EUID" -eq 0 ] || { echo "Ejecuta: sudo bash $0"; exit 1; }
trap 'modprobe psmouse' EXIT   # pase lo que pase, el touchpad vuelve a cargarse
senales() { awk '/i8042/ && $1=="12:" {s=0; for(i=2;i<=NF;i++){ if($i ~ /^[0-9]+$/) s+=$i; else break }; print s}' /proc/interrupts; }
medir() { local a b; a=$(senales); sleep 8; b=$(senales); echo $(( (b - a) / 8 )); }

echo "NO toques el touchpad hasta que termine (unos 25 segundos)."
sleep 3
antes=$(medir); echo "Antes:   $antes señales por segundo"
modprobe -r psmouse; sleep 2; modprobe psmouse; sleep 3
despues=$(medir); echo "Después: $despues señales por segundo"
echo "Sin tocarlo, lo normal es 0."
