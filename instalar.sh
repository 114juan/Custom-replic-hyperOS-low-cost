#!/bin/bash
# Instala el escritorio en otro equipo con Arch o EndeavourOS + XFCE.
#   ./instalar.sh                 solo muestra qué cambiaría
#   ./instalar.sh --usuario       copia lo de la carpeta personal (guarda antes lo que haya)
#   sudo ./instalar.sh --sistema  copia lo del sistema; lo atado a un modelo concreto solo se copia en ese modelo
# No instala paquetes, no toca el arranque, las particiones ni el cortafuegos.
set -u; cd "$(dirname "$(readlink -f "$0")")" || exit 1
modo=${1:-ver}
copia() { # origen destino carpeta-personal usuario
  local t; t=$(mktemp); cp "$1" "$t"
  grep -qI . "$1" && sed -i "s#@HOME@#$3#g; s#@USUARIO@#$4#g" "$t"
  if cmp -s "$t" "$2"; then rm "$t"; return; fi
  if [ "$modo" = ver ]; then [ -e "$2" ] && echo "  cambia  $2" || echo "  nuevo   $2"; rm "$t"; return; fi
  if [ -e "$2" ]; then mkdir -p "$guarda$(dirname "$2")"; cp -p "$2" "$guarda$2"; fi
  mkdir -p "$(dirname "$2")"; install -m "$(stat -c %a "$1")" "$t" "$2"; rm "$t"; echo "  $2"
}
equipo=$(cat /sys/class/dmi/id/board_name 2>/dev/null); cpu=$(grep -m1 'model name' /proc/cpuinfo)
sirve() { # piezas que dependen del aparato
  case $1 in
    *bateria-real*) [ "$equipo" = 84EC ];;                              # HP Stream 14: lee el chip de su batería
    *potencia-cpu*|*limite-chip*) [ "$equipo" = 84EC ] && [[ $cpu = *N4000* ]];;
    *touchpad-modo-raton*) [ "$equipo" = 84EC ];;
    *) true;;
  esac
}
fecha=$(date +%Y%m%d-%H%M%S)
if [ "$modo" = ver ] || [ "$modo" = --usuario ]; then
  [ "$EUID" -ne 0 ] || { echo "Lo de usuario se ejecuta sin sudo."; exit 1; }
  guarda=$HOME/Respaldo-replica/$fecha; echo "Carpeta personal:"
  while IFS= read -r -d '' f; do copia "$f" "$HOME/${f#usuario/}" "$HOME" "$(id -un)"; done < <(find usuario -type f -print0)
  if [ "$modo" = --usuario ]; then
    echo "Compilo los programas pequeños:"; b=$HOME/.local/bin; h=$HOME/.local/share/hyperos; mkdir -p "$b"
    gcc -O2 -o "$b/teclas-raton" "$HOME/setup/teclas-raton.c" -lX11 -lXtst -lm && echo "  teclas-raton"
    # shellcheck disable=SC2046
    gcc -O2 -o "$b/agentes-suave" "$HOME/setup/agentes/agentes-suave.c" $(pkg-config --cflags --libs libsystemd) && echo "  agentes-suave"
    # shellcheck disable=SC2046
    gcc -O2 -o "$b/pixeles" "$HOME/setup/pixeles.c" $(pkg-config --cflags --libs cairo-xlib xext x11) && echo "  pixeles"
    # shellcheck disable=SC2046
    gcc -O2 -o "$b/hyper-ventanas" "$h/hyper-ventanas.c" -lX11 -lXext -lXcomposite -lXi -lXfixes -lXdamage -lm && echo "  hyper-ventanas"
    # shellcheck disable=SC2046
    gcc -O2 -o "$b/hyper-mostrar" "$h/hyper-mostrar.c" $(pkg-config --cflags --libs gio-2.0) && echo "  hyper-mostrar"
    gcc -O2 -o "$b/hyper-azul" "$h/hyper-azul.c" $(pkg-config --cflags --libs libsystemd) && echo "  hyper-azul"
    gcc -O2 -shared -fPIC "$h/franjas.c" -o "$h/franjas.so" -lm && echo "  franjas.so (iconos)"
    gcc -O2 -o "$b/hyper-lanza" "$h/hyper-lanza.c" && echo "  hyper-lanza (abre los programas en nombre del panel)"
    gcc -O2 -shared -fPIC -o "$h/fija/fija.so" "$h/fija/fija.c" && echo "  fija.so (el panel no se va a la memoria de intercambio)"
    # shellcheck disable=SC2046
    gcc -O2 -o "$h/hyper-reloj" "$h/hyper-reloj.c" $(pkg-config --cflags --libs cairo-xlib x11) -lm && echo "  hyper-reloj (cópialo a /usr/lib/xfce4-screensaver/)"
    echo "Quedan a mano (tardan varios minutos): $h/ajustes/compilar.sh, $h/archivos/compilar.sh, $h/entrada/compilar.sh y $h/bloqueo/compilar.sh"
    echo "Inicio de sesión: después de compilarlo, sudo bash $h/entrada/instala.sh $h/entrada/hecho/hyper-entrada (con --quita vuelve al de fábrica)"
    echo "Pantalla de bloqueo: después de compilarla, sudo bash $h/bloqueo/instala.sh (necesita xfce4-screensaver con el tema hyper-reloj; con --quita vuelve la de fábrica)"
    echo "Compositor con parche (opcional): $h/picom/LEEME. Sin él se usa el del sistema."
    echo "Los ajustes de XFCE están en xfce/: cópialos con la sesión cerrada (lee el README)."
    [ -d "$guarda" ] && echo "Lo que había antes: $guarda"
  fi
fi
if [ "$modo" = ver ] || [ "$modo" = --sistema ]; then
  [ "$modo" = ver ] || [ "$EUID" -eq 0 ] || { echo "Lo del sistema necesita sudo."; exit 1; }
  u=${SUDO_USER:-$(id -un)}; guarda=/var/backups/replica/$fecha; echo "Sistema:"
  while IFS= read -r -d '' f; do
    if sirve "$f"; then copia "$f" "/${f#sistema/}" "$(getent passwd "$u" | cut -d: -f6)" "$u"; else echo "  omito   /${f#sistema/} (no es el mismo equipo)"; fi
  done < <(find sistema -type f -print0)
  if [ "$modo" = --sistema ]; then
    if sirve potencia-cpu; then gcc -O2 -o /usr/local/bin/limite-chip usuario/setup/potencia/limite-chip.c; fi
    if sirve bateria-real; then install -Dm644 usuario/setup/bateria/bateria-real.aml /usr/local/lib/bateria-real/bateria-real.aml; fi
    systemctl daemon-reload; echo "Nada se ha activado. Para activar, por ejemplo: sudo systemctl enable --now potencia-cpu"
    [ -d "$guarda" ] && echo "Lo que había antes: $guarda"
  fi
fi
exit 0
