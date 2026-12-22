#!/bin/bash
# Compila la pantalla de bloqueo en hecho/ (tarda un par de minutos). Con «ensayo» sale otra que NO sirve para bloquear: usa las reglas de HYPER_PAM. Instalar: sudo bash instala.sh
set -e; F="$(cd "$(dirname "$0")" && pwd)"; Q="$F/../entrada/qml"; M=$1; O="$HOME/.cache/hyper-bloqueo-obra$M"; mkdir -p "$O" "$F/hecho"; cd "$O"
for s in cara gafas zetas; do /usr/lib/qt6/bin/qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$Q/$s.frag.qsb" "$Q/$s.frag"; done
qmake6 "$F/bloqueo.pro" ${M:+CONFIG+=ensayo}; nice -n 15 make -j2; if [ -n "$M" ]; then echo "ensayo: $O/hyper-bloqueo"; else install -m755 hyper-bloqueo "$F/hecho/"; echo "listo: $F/hecho/hyper-bloqueo"; fi
