#!/bin/bash
set -euo pipefail

# Die Liste kommt je nach Desktop aus desktop/<name>/flatpaks.list.
# Beide Pfade lassen sich für Tests überschreiben.
LISTE="${LIA_FLATPAK_LIST:-/usr/share/lia/flatpaks.list}"
MARKIERUNG="${LIA_FIRSTBOOT_MARKER:-/var/lib/lia-firstboot.done}"

# Kommentare und Leerzeilen überspringen
mapfile -t APPS < <(grep -vE '^[[:space:]]*(#|$)' "$LISTE")
if [ "${#APPS[@]}" -eq 0 ]; then
    echo "Keine Flatpaks in $LISTE gefunden" >&2
    exit 1
fi

# Flathub-Remote systemweit hinzufügen, falls noch nicht vorhanden
flatpak remote-add --if-not-exists --system flathub \
    https://dl.flathub.org/repo/flathub.flatpakrepo

# Flatpaks systemweit installieren
flatpak install -y --system flathub "${APPS[@]}"

# Markierung setzen, damit der Dienst beim nächsten Boot nicht erneut läuft
touch "$MARKIERUNG"
