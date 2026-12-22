#!/bin/bash
# Parte con sudo: servidores, actualización, paquetes de los repos, timers y zram.
# No toca arranque, particiones ni cortafuegos. No activa ssh, tailscale, wireguard ni cloudflared.
set -euo pipefail
[ "$EUID" -eq 0 ] || { echo "Ejecuta: sudo bash $0"; exit 1; }

# Registro de errores y resultado, legible sin sudo
LOG="$(dirname "$(readlink -f "$0")")/1-sistema.log"
echo "inicio $(date '+%F %T')" > "$LOG"
paso=inicio
trap 'r=$?; echo "fin $(date +%T) codigo=$r paso=$paso" >> "$LOG"; [ $r -eq 0 ] || echo "==> FALLO en: $paso (codigo $r). Detalle en $LOG"' EXIT

echo "==> Servidores de pacman"
ML=/etc/pacman.d/mirrorlist
[ -e "$ML.bak" ] || cp "$ML" "$ML.bak"
for s in 'https://geo.mirror.pkgbuild.com/$repo/os/$arch' 'https://mirrors.kernel.org/archlinux/$repo/os/$arch'; do
  grep -qxF "Server = $s" "$ML" || echo "Server = $s" >> "$ML"
done
grep '^Server' "$ML"

PAQUETES=(
  base-devel git github-cli ripgrep fd jq tmux bubblewrap npm pacman-contrib
  openai-codex
  cloudflared wireguard-tools tailscale openssh
  uv just bat git-delta lazygit
  zram-generator
  alsa-lib at-spi2-core gtk3 libcups libxss libxtst libxkbcommon-x11 nss ttf-liberation xdg-utils
)

paso=descarga
echo "==> Descarga (solo baja, no instala; reintenta si se corta)"
ok=0
for i in 1 2 3; do
  if pacman -Syuw --needed --noconfirm "${PAQUETES[@]}" 2> >(tee -a "$LOG" >&2); then ok=1; break; fi
  echo "Intento $i fallido" | tee -a "$LOG"; sleep 3
done
[ "$ok" -eq 1 ]

paso=instalacion
echo "==> Instalación (revisa la lista y pulsa S o Intro)"
pacman -Su --needed "${PAQUETES[@]}" 2> >(tee -a "$LOG" >&2)

paso=timers
echo "==> Timers"
systemctl enable --now fstrim.timer paccache.timer

paso=zram
echo "==> zram"
if [ ! -e /etc/systemd/zram-generator.conf ]; then
  printf '[zram0]\nzram-size = min(ram / 2, 4096)\ncompression-algorithm = zstd\nswap-priority = 100\n' > /etc/systemd/zram-generator.conf
fi
systemctl daemon-reload
systemctl start systemd-zram-setup@zram0.service
swapon --show

paso=servicios
echo "==> Servicios de red (deben salir disabled/inactive)"
for s in sshd tailscaled cloudflared; do
  echo "$s: $(systemctl is-enabled $s 2>/dev/null || true) $(systemctl is-active $s 2>/dev/null || true)"
done
echo "==> LISTO"
