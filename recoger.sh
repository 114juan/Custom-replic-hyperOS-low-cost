#!/bin/bash
# Trae al repositorio el estado actual del equipo, según lista.txt. No cambia nada del equipo ni publica nada.
# Después: git diff, git commit y git push.
cd "$(dirname "$(readlink -f "$0")")" || exit 1
rm -rf usuario sistema xfce documentos/investigacion.md; faltan=0
while IFS= read -r l; do
  [[ $l = *' -> '* && $l != \#* ]] || continue
  o=${l%% -> *} d=${l##* -> }; case $o in \~/*) o=$HOME/${o:2};; esac
  [ -e "$o" ] || { echo "falta: $o"; faltan=1; continue; }
  mkdir -p "$(dirname "$d")"; cp -RL --preserve=mode "$o" "$d"
done < lista.txt
find usuario sistema \( -name '*.n' -o -name '*.nuevo' -o -name '*~' -o -name '__pycache__' -o -name 'hecho' -o -name 'prueba-20*.csv' \) -exec rm -rf {} + 2>/dev/null
# las redes wifi y otros elementos que recuerda la bandeja del sistema no se guardan
python3 -I - xfce/xfce4-panel.xml <<'P'
import re,sys
f=sys.argv[1]; s=open(f).read()
s=re.sub(r'\s*<property name="known-(legacy-)?items" type="array">.*?</property>','',s,flags=re.S); open(f,'w').write(s)
P
# rutas y usuario propios -> marcas que instalar.sh vuelve a rellenar
grep -rlIZ "$HOME" usuario sistema xfce documentos | xargs -0r sed -i "s#$HOME#@HOME@#g"
sed -i "s/^$(id -un) /@USUARIO@ /" sistema/etc/security/limits.d/90-hyperos.conf
{ echo "# Paquetes instalados a propósito (pacman -Qqen)"; pacman -Qqen; } > paquetes.txt
{ echo "# Paquetes de AUR (pacman -Qqem)"; pacman -Qqem; } > paquetes-aur.txt
./revisa-privado.sh || { echo "No publiques hasta quitar lo de arriba."; exit 1; }
git status --short | head -40; exit $faltan
