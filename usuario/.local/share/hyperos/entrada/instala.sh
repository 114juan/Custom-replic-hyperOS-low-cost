#!/bin/bash
# Instala el inicio de sesion. Uso: sudo bash instala.sh BINARIO    |   volver al de fabrica: sudo bash instala.sh --quita
set -e; D=$(dirname "$(readlink -f "$0")"); C=/etc/lightdm/lightdm.conf
cambia(){ sed "s/^greeter-session=.*/greeter-session=$1/" $C > $C.nuevo; grep -qx "greeter-session=$1" $C.nuevo; chmod --reference=$C $C.nuevo; chown --reference=$C $C.nuevo; mv $C.nuevo $C; }
if [ "$1" = --quita ]; then cambia lightdm-slick-greeter; echo "vuelve el de fabrica"; exit; fi
install -Dm755 "$1" /usr/local/lib/hyper-entrada/hyper-entrada; install -m644 "$D/fuentes.conf" /usr/local/lib/hyper-entrada/fuentes.conf; install -m755 "$D/hyper-entrada-sesion" /usr/local/bin/hyper-entrada-sesion
printf '[Desktop Entry]\nName=Hyper Entrada\nComment=Inicio de sesion estilo HyperOS\nExec=/usr/local/bin/hyper-entrada-sesion\nType=Application\n' > /usr/share/xgreeters/hyper-entrada.desktop
cambia hyper-entrada; echo instalado
