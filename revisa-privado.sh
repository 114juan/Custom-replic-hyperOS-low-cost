#!/bin/bash
# Impide publicar datos privados. Lo usan recoger.sh y el gancho de git antes de cada commit.
# Los datos concretos de este equipo (red, nombre, correos) se leen en el momento: no están escritos aquí.
# Además lee ~/.config/repo-privado.txt, si existe: una expresión por línea que nunca debe salir.
cd "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)" || exit 1
fijos='gh[pousr]_[A-Za-z0-9]{20,}|github_pat_|sk-[A-Za-z0-9_-]{20,}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{30,}|BEGIN [A-Z ]*PRIVATE KEY|[A-Za-z0-9._%+-]+@(gmail|hotmail|outlook|icloud|yahoo)\.[a-z]+|sudo (-[A-Za-z]+ +)*-S.*<<<|echo +[^|]*\| *sudo +-S'
lista=$(mktemp); trap 'rm -f "$lista"' EXIT
{ echo "/home/$(id -un)"; hostname; nmcli -t -f NAME connection show 2>/dev/null | grep -vxE 'lo|docker0|virbr0|Wired.*|Conexión cableada.*' | sed 's/\\:/:/g'; cat /etc/machine-id; findmnt -no UUID /; git config --global user.email; cat ~/.config/repo-privado.txt 2>/dev/null; } | awk 'length($0) > 5' | sort -u > "$lista"
mapfile -d '' -t archivos < <(git ls-files -z --cached --others --exclude-standard)
mal=0
for f in "${archivos[@]}"; do
  [ -f "$f" ] || continue
  # los números de línea se muestran; el dato no
  a=$(grep -anE "$fijos" -- "$f" | cut -d: -f1 | paste -sd,); b=$(grep -anFf "$lista" -- "$f" | cut -d: -f1 | paste -sd,)
  [ "$f" = revisa-privado.sh ] && a=''
  [ -n "$a$b" ] && { echo "PRIVADO en $f, líneas: $a $b"; mal=1; }
done
[ $mal = 0 ] && echo "Sin datos privados en ${#archivos[@]} archivos."
exit $mal
