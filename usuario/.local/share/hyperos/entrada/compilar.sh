#!/bin/bash
# Compila el inicio de sesion y deja el programa en hecho/ (tarda unos minutos). Instalar despues: sudo bash instala.sh hecho/hyper-entrada
set -e; F="$(cd "$(dirname "$0")" && pwd)"; O="${1:-$HOME/.cache/hyper-entrada-obra}"; mkdir -p "$O" "$F/hecho"; cd "$O"
for s in cara gafas zetas; do /usr/lib/qt6/bin/qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$F/qml/$s.frag.qsb" "$F/qml/$s.frag"; done
qmake6 "$F/entrada.pro"; nice -n 15 make -j2; install -m755 hyper-entrada "$F/hecho/"; echo "listo: $F/hecho/hyper-entrada"
