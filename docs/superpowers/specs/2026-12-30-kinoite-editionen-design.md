# Design: Kinoite-Editionen (KDE Plasma)

Stand: 2026-12-30 · Status: freigegeben

## Ziel

LIA-Workstation gibt es zusätzlich auf Basis von Fedora Kinoite, in denselben
drei Editionen und für dieselben Fedora-Versionen (44 `stable`, 45 `testing`).
Die Kinoite-Images enthalten keine GNOME-Shell, keine GNOME-Extensions und kein
GNOME-Theme.

| Edition | Silverblue (unverändert) | Kinoite (neu) |
|---|---|---|
| Basis | `lia-workstation` | `lia-kinoite-workstation` |
| Office | `lia-office-workstation` | `lia-kinoite-office-workstation` |
| Developer | `lia-developer-workstation` | `lia-kinoite-developer-workstation` |

## Nicht-Ziele

- Keine inhaltliche Änderung an den Silverblue-Images, ihren Namen oder Tags.
  Einzige Ausnahme: Planify und Iotas entfallen (siehe unten).
- Kein automatischer Umstieg bestehender Silverblue-Systeme. Kinoite wird für
  Neuinstallationen empfohlen.
- Kein eigenes Plasma-Theme; es bleibt beim Fedora-Standard.

## Ansätze

1. **Gemeinsame `Containerfile.base` mit Desktop-Stufen (gewählt).** Änderungen
   am gemeinsamen Teil gelten für beide Desktops. Nachteil: Der Umbau berührt
   den Silverblue-Build und muss dort gegengeprüft werden.
2. **Eigene `Containerfile.kinoite.*`.** Leicht zu lesen und ohne Risiko für
   Silverblue, aber jeder Fix müsste doppelt gepflegt werden.

## Aufbau

### `Containerfile.base`

```dockerfile
ARG FEDORA_VERSION=44
ARG DESKTOP=silverblue
FROM quay.io/fedora/fedora-${DESKTOP}:${FEDORA_VERSION} AS common
FROM common AS desktop-silverblue
FROM common AS desktop-kinoite
FROM desktop-${DESKTOP}
```

- **common:** ClamAV, Multimedia, Starship, Netbird, allgemeine Pakete,
  Schriften, Tela-Icons, LibreOffice, gemeinsames `etc/skel`.
- **desktop-silverblue:** `gnome-tweaks`, Pop-Shell, User-Theme, die selbst
  gebauten Extensions samt dash-to-panel-Patch, GTK-/Rewaita-Theme.
- **desktop-kinoite:** `libreoffice-kf6`, `nextcloud-client-dolphin` und Kontact
  (`kontact kmail korganizer kaddressbook kdepim-runtime kdepim-addons`).
- **Abschluss:** Firstboot-Dienst, `systemctl enable`, Update-Timer.

Der Tela-Schritt braucht nur `git` und wird vom Extension-Build getrennt, damit
Kinoite die Entwicklungswerkzeuge nicht vorübergehend installieren muss.

### Office und Developer

Neues Build-Arg `BASE_IMAGE` (Standard `ghcr.io/pwfraley/lia-workstation`):
`FROM ${BASE_IMAGE}:${FEDORA_VERSION}`. Die Paketlisten bleiben gleich.

### Desktop-spezifische Dateien

Dateien, die nur ein Desktop braucht, liegen unter `desktop/<name>/`:

- `desktop/silverblue/etc/skel/`: `.config/gtk-3.0`, `.config/gtk-4.0`,
  `.local/share/themes/rewaita` (aus `etc/skel` verschoben)
- `desktop/<name>/flatpaks.list`: wird nach `/usr/share/lia/flatpaks.list`
  kopiert und von `lia-firstboot.sh` gelesen

### Programme auf Kinoite

| Silverblue | Kinoite |
|---|---|
| Bazaar | Discover (im Kinoite-Image bereits enthalten) |
| Secrets | KeePassXC (Flatpak `org.keepassxc.KeePassXC`) |
| Evolution | Kontact (RPM) |
| Extension Manager, Rewaita | entfällt |
| Pods, Flatseal, ClamUI, OnlyOffice, Kooha, OBS samt Plugins, Gitte | gleich |
| Planify, Iotas | entfällt in allen Images |

Planify und Iotas werden nur bei Neuinstallationen nicht mehr eingerichtet. Auf
bestehenden Systemen bleiben sie installiert, da der Erststart dort nicht erneut
läuft.

**Kontact als RPM statt Flatpak:** Kinoite bringt den Datendienst Akonadi
bereits mit. Das Flatpak hat einen eigenen Akonadi und beansprucht denselben
D-Bus-Namen (`org.freedesktop.Akonadi`), was Konflikte erwarten lässt. Die RPMs
nutzen den vorhandenen Dienst und kosten rund 174 MB. `kdepim-runtime` enthält
eine fertige Nextcloud-Vorlage für Kalender, Aufgaben und Kontakte (CalDAV/
CardDAV). E-Mail wird separat per IMAP/SMTP eingerichtet.

### CI

- Die Matrix erhält die Dimension `desktop`: 4 parallele Jobs statt 2.
- `fail-fast: false` bleibt, sodass kein Desktop den anderen aufhält.
- Eigene Cache-Scopes je Desktop, Edition und Version.
- Speicherplatz auf dem Runner beobachten: Kinoite ist entpackt gut 1 GB größer.
  Reicht er nicht, wird vor dem Build aufgeräumt.

### Dokumentation

README (Editionen, Installation, Hinweis zum Umstieg), `CLAUDE.md` und
`AGENTS.md` werden ergänzt.

## Prüfung

1. Basis für beide Desktops lokal mit Podman bauen (44).
2. Silverblue: Paketliste und `/etc/skel` vor und nach dem Umbau vergleichen;
   es darf keine unbeabsichtigten Unterschiede geben.
3. Kinoite: `gnome-shell`, `mutter` und `gdm` sind nicht installiert;
   `plasmalogin.service` ist aktiviert.
4. Office und Developer auf der lokalen Kinoite-Basis bauen.
5. Boot-Test in einer VM: Anmeldung, Firstboot-Flatpaks, Kontact mit Nextcloud.
6. Version 45 über die CI.

Bisher geprüft (Trockenlauf in den Kinoite-Images 44 und 45): Basis-,
Multimedia-, LibreOffice-, Office- und die Fedora-Pakete der Developer-Edition
lassen sich auflösen. Die Kontact-Pakete sind bisher nur für 44 geprüft. Nicht
geprüft sind Starship, Netbird, VS Code und Claude Desktop.

## Manuell nach dem ersten Push

Sichtbarkeit der drei neuen GHCR-Pakete prüfen und gegebenenfalls auf „public“
stellen.
