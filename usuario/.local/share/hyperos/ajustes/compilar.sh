#!/bin/bash
# Compila e instala hyper-ajustes con prioridad baja (varios minutos la primera vez).
# "compilar.sh rapido" no precompila el QML ni instala: solo para desarrollar.
set -e
F="$(cd "$(dirname "$0")" && pwd)"; O="$HOME/.cache/hyper-ajustes-obra"
if [ "$1" = rapido ]; then O="$O/rapido"; mkdir -p "$O"; cd "$O"; qmake6 CONFIG+=rapido "$F/ajustes.pro"; exec nice -n 15 make -k -j1; fi
O="$O/final"; mkdir -p "$O"; cd "$O"; qmake6 "$F/ajustes.pro"; nice -n 15 make -j1
cp "$F/qml/Indice.js" "$HOME/.config/quickshell/hyperos/Indice.js" 2>/dev/null || true   # el buscador del panel usa el mismo indice
install -m755 hyper-ajustes "$HOME/.local/bin/hyper-ajustes.nuevo"; mv -f "$HOME/.local/bin/hyper-ajustes.nuevo" "$HOME/.local/bin/hyper-ajustes"
