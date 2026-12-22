#!/bin/bash
# Pantalla de bloqueo. Uso: sudo bash instala.sh   |   volver a la de fabrica: sudo bash instala.sh --quita   |   (lo usa pacman al actualizar xfce4-screensaver: --repone)
set -e; D=$(dirname "$(readlink -f "$0")"); B=/usr/local/lib/hyper-bloqueo; X=/usr/lib/xfce4-screensaver-dialog; G=/etc/pacman.d/hooks/hyper-bloqueo.hook
nuestro(){ head -c 400 $X 2>/dev/null | grep -aq 'hyper-bloqueo:'; }
pon(){ if ! nuestro; then cp -p $X $X.fabrica.nuevo; mv -f $X.fabrica.nuevo $X.fabrica; fi; [ -x $X.fabrica ]; install -m755 $B/hyper-bloqueo-cuadro $X.nuevo; mv -f $X.nuevo $X; }
case $1 in
--quita) nuestro && mv -f $X.fabrica $X; [ -e $G ] && mv -f $G $B/hyper-bloqueo.hook.quitado; echo "vuelve la de fabrica";;
--repone) pon;;
*) install -Dm755 "$D/hecho/hyper-bloqueo" $B/hyper-bloqueo.nuevo; mv -f $B/hyper-bloqueo.nuevo $B/hyper-bloqueo; install -m644 "$D/fuentes.conf" $B/fuentes.conf; install -m755 "$D/hyper-bloqueo-cuadro" $B/hyper-bloqueo-cuadro; install -m755 "$D/instala.sh" $B/instala.sh
  pon; install -d /etc/pacman.d/hooks
  printf '[Trigger]\nOperation = Install\nOperation = Upgrade\nType = Path\nTarget = usr/lib/xfce4-screensaver-dialog\n[Action]\nDescription = Pantalla de bloqueo estilo HyperOS...\nWhen = PostTransaction\nExec = %s/instala.sh --repone\n' $B > $G; echo instalado;;
esac
