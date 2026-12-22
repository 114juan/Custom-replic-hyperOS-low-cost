#!/bin/bash
# Compila e instala hyper-archivos con prioridad baja (unos 8 min la primera vez)
set -e; F="$(cd "$(dirname "$0")" && pwd)"; O="${1:-$HOME/.cache/hyper-archivos-obra}"; mkdir -p "$O"; cd "$O"
qmake6 "$F/archivos.pro"; nice -n 15 make -j1; install -m755 hyper-archivos "$HOME/.local/bin/hyper-archivos.nuevo"; mv -f "$HOME/.local/bin/hyper-archivos.nuevo" "$HOME/.local/bin/hyper-archivos"
