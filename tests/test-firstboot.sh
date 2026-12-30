#!/bin/bash
# Testet usr/libexec/lia-firstboot.sh mit einem flatpak-Stub, ohne Container.
# Aufruf: bash tests/test-firstboot.sh
set -uo pipefail
cd "$(dirname "$0")/.."

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
FEHLER=0

ok()     { echo "ok      $1"; }
fehler() { echo "FEHLER  $1"; FEHLER=1; }
pruefe() { local name=$1; shift; if "$@"; then ok "$name"; else fehler "$name"; fi; }

mkdir "$TMP/bin"
cat > "$TMP/bin/flatpak" <<'STUB'
#!/bin/bash
echo "$*" >> "$STUB_LOG"
[ "$1" != install ] || exit "${STUB_RC:-0}"
STUB
chmod +x "$TMP/bin/flatpak"

# Führt das Skript mit der angegebenen Liste aus; Ergebnis in RC, $TMP/log, $TMP/done
starte() {
    rm -f "$TMP/log" "$TMP/done"
    PATH="$TMP/bin:$PATH" STUB_LOG="$TMP/log" STUB_RC="${2:-0}" \
        LIA_FLATPAK_LIST="$1" LIA_FIRSTBOOT_MARKER="$TMP/done" \
        bash usr/libexec/lia-firstboot.sh > "$TMP/out" 2>&1
    RC=$?
}
installiert()      { grep -q '^install' "$TMP/log" 2>/dev/null; }
nicht()            { ! "$@"; }

printf '# Kommentar\n\norg.a.A\norg.b.B\n' > "$TMP/liste"
starte "$TMP/liste"
pruefe "Liste: Exit 0" [ "$RC" -eq 0 ]
pruefe "Liste: nur App-IDs an flatpak" \
    [ "$(grep '^install' "$TMP/log" 2>/dev/null)" = "install -y --system flathub org.a.A org.b.B" ]
pruefe "Liste: Markierung gesetzt" [ -e "$TMP/done" ]

starte "$TMP/fehlt"
pruefe "Liste fehlt: Fehler" [ "$RC" -ne 0 ]
pruefe "Liste fehlt: keine Markierung" [ ! -e "$TMP/done" ]
pruefe "Liste fehlt: keine Installation" nicht installiert

printf '# nur Kommentar\n\n' > "$TMP/leer"
starte "$TMP/leer"
pruefe "Liste leer: Fehler" [ "$RC" -ne 0 ]
pruefe "Liste leer: keine Markierung" [ ! -e "$TMP/done" ]
pruefe "Liste leer: keine Installation" nicht installiert

starte "$TMP/liste" 1
pruefe "Installation scheitert: Fehler" [ "$RC" -ne 0 ]
pruefe "Installation scheitert: keine Markierung" [ ! -e "$TMP/done" ]

for desktop in silverblue kinoite; do
    liste=desktop/$desktop/flatpaks.list
    if [ ! -s "$liste" ]; then fehler "$liste vorhanden"; continue; fi
    pruefe "$liste: keine doppelten IDs" [ -z "$(grep -vE '^\s*(#|$)' "$liste" | sort | uniq -d)" ]
    pruefe "$liste: ohne Planify und Iotas" nicht grep -qE 'planify|Iotas' "$liste"
done

exit "$FEHLER"
