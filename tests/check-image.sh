#!/bin/bash
# Prüft ein gebautes Image auf die erwarteten Inhalte.
# Aufruf: bash tests/check-image.sh <image> <silverblue|kinoite> <base|office|developer>
set -uo pipefail
cd "$(dirname "$0")/.."

if [ $# -ne 3 ] || [[ ! $2 =~ ^(silverblue|kinoite)$ ]] || [[ ! $3 =~ ^(base|office|developer)$ ]]; then
    echo "Aufruf: $0 <image> <silverblue|kinoite> <base|office|developer>" >&2
    exit 2
fi

podman run --rm -i --security-opt label=disable \
    -v "$PWD/desktop/$2/flatpaks.list:/tmp/erwartete-flatpaks.list:ro" \
    "$1" bash -s "$2" "$3" <<'IMAGE'
DESKTOP=$1 EDITION=$2 FEHLER=0
fehler() { echo "FEHLER  $1"; FEHLER=1; }

pakete()      { for p; do rpm -q "$p" >/dev/null || fehler "Paket fehlt: $p"; done; }
keine_pakete(){ for p; do ! rpm -q "$p" >/dev/null || fehler "Paket unerwünscht: $p"; done; }
pfade()       { for p; do [ -e "$p" ] || fehler "Pfad fehlt: $p"; done; }
keine_pfade() { for p; do [ ! -e "$p" ] || fehler "Pfad unerwünscht: $p"; done; }
dienste()     { for d; do [ "$(systemctl is-enabled "$d" 2>/dev/null)" = enabled ] || fehler "Dienst nicht aktiviert: $d"; done; }

. /etc/os-release
[ "${VARIANT_ID:-}" = "$DESKTOP" ] || fehler "VARIANT_ID ist '${VARIANT_ID:-}', erwartet '$DESKTOP'"

pakete starship kitty zsh vlc ffmpeg libreoffice-writer nextcloud-client
dienste lia-firstboot.service rpm-ostreed-automatic.timer clamd@scan.service clamav-freshclam.service
pfade /usr/share/icons/Tela-circle /etc/skel/.zshrc /etc/skel/.config/kitty/kitty.conf
cmp -s /usr/share/lia/flatpaks.list /tmp/erwartete-flatpaks.list || fehler "flatpaks.list weicht vom Repo ab"

EXT=/usr/share/gnome-shell/extensions
case $DESKTOP in
silverblue)
    pakete gnome-shell gnome-tweaks
    pfade "$EXT/dash-to-panel@jderose9.github.com" "$EXT/AlphabeticalAppGrid@stuarthayhurst" \
        "$EXT/appindicatorsupport@rgcjonas.gmail.com" "$EXT/clipboard-indicator@tudmotu.com" \
        "$EXT/pop-shell@system76.com" /etc/skel/.config/gtk-4.0/gtk.css
    ;;
kinoite)
    keine_pakete gnome-shell mutter gdm gnome-tweaks
    pakete plasma-discover kontact kmail korganizer kaddressbook kdepim-runtime kdepim-addons \
        libreoffice-kf6 nextcloud-client-dolphin
    dienste plasmalogin.service
    keine_pfade /etc/skel/.config/gtk-3.0 /etc/skel/.config/gtk-4.0 \
        /etc/skel/.local/share/themes/rewaita "$EXT"
    ;;
esac

case $EDITION in
office)    pakete hledger ;;
developer)
    pakete code virt-manager dotnet-sdk-10.0
    # Das Paket heißt inzwischen claude-desktop-unofficial
    rpm -q --whatprovides claude-desktop >/dev/null || fehler "Paket fehlt: claude-desktop"
    ;;
esac

[ "$FEHLER" -ne 0 ] || echo "ok      $DESKTOP/$EDITION"
exit "$FEHLER"
IMAGE
