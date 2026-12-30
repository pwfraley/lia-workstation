# Kinoite-Editionen: Umsetzungsplan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Alle drei LIA-Editionen gibt es zusätzlich auf Basis von Fedora Kinoite, ohne die Silverblue-Images ungewollt zu verändern.

**Architecture:** `Containerfile.base` wird mehrstufig: gemeinsame Stufe `common`, darauf `desktop-silverblue` bzw. `desktop-kinoite`, ausgewählt über das Build-Arg `DESKTOP`. Office und Developer wählen ihre Basis über `BASE_IMAGE`. Die CI baut die Matrix Desktop × Fedora-Version.

**Tech Stack:** Containerfile (Podman lokal, BuildKit in der CI), dnf5, Bash, GitHub Actions.

**Spec:** `docs/superpowers/specs/2026-12-30-kinoite-editionen-design.md`

## Global Constraints

- Fedora 44 = `stable`, 45 = `testing`; Standardwerte: `FEDORA_VERSION=44`, `DESKTOP=silverblue`.
- Neue Images: `lia-kinoite-workstation`, `lia-kinoite-office-workstation`, `lia-kinoite-developer-workstation`. Bestehende Namen und Tags bleiben.
- Silverblue bleibt inhaltlich gleich; einzige Ausnahme: Planify und Iotas entfallen.
- Kinoite enthält weder `gnome-shell`, `mutter`, `gdm` noch `gnome-tweaks`.
- Jedes `dnf5 install` endet im selben `RUN` mit `dnf5 clean all`; Heruntergeladenes wird im selben Layer gelöscht.
- Kommentare, Doku und Commit-Texte auf Deutsch.
- Arbeit auf dem Branch `kinoite-editionen`. `GNOME-Haenger-Analyse-2026-12-16.md` nicht mitcommitten. Kein Push ohne OK des Nutzers.
- Lokal höchstens zwei Image-Builds gleichzeitig.

## Review Focus

1. Flatpak-Liste fehlt oder ist leer: Erststart bricht mit Fehler ab und setzt **keine** Fertig-Markierung (Task 1).
2. `flatpak install` scheitert, z. B. ohne Netz: keine Markierung, nächster Boot versucht es erneut (Task 1).
3. Kommentare und Leerzeilen in der Liste landen nicht als App-ID bei Flatpak (Task 1).
4. GTK-/Rewaita-Dateien gelangen über das gemeinsame `etc/skel` ins Kinoite-Image (Task 2).
5. Kinoite-Edition erbt versehentlich von der Silverblue-Basis (Task 3).

## Dateien

| Datei | Aufgabe |
|---|---|
| `Containerfile.base` | Stufen `common`, `desktop-*`, Abschluss |
| `Containerfile.office`, `Containerfile.developer` | `BASE_IMAGE` |
| `desktop/silverblue/flatpaks.list`, `desktop/kinoite/flatpaks.list` | App-IDs, eine pro Zeile, `#` = Kommentar |
| `desktop/silverblue/etc/skel/` | GTK-Konfiguration und Rewaita-Theme |
| `usr/libexec/lia-firstboot.sh` | liest die Liste |
| `tests/test-firstboot.sh` | Test ohne Container |
| `tests/check-image.sh` | prüft ein gebautes Image |
| `.github/workflows/build-images.yml` | Matrix |
| `README.md`, `CLAUDE.md`, `AGENTS.md` | Doku |

---

### Task 1: Erststart liest die Flatpak-Liste

**Files:** Create `tests/test-firstboot.sh`, `desktop/{silverblue,kinoite}/flatpaks.list`; Modify `usr/libexec/lia-firstboot.sh`

**Interfaces:**
- Produces: Das Skript liest `${LIA_FLATPAK_LIST:-/usr/share/lia/flatpaks.list}` und setzt `${LIA_FIRSTBOOT_MARKER:-/var/lib/lia-firstboot.done}`.

- [ ] **Step 1: Branch und Vergleichsbasis.** Branch `kinoite-editionen` anlegen, Spec und Plan committen. Den Stand von `main` per `git worktree` ins Scratchpad auschecken und dort im Hintergrund bauen: `podman build --pull=newer -f Containerfile.base -t localhost/lia-baseline:44 .`
- [ ] **Step 2: Test schreiben.** `tests/test-firstboot.sh` legt ein `flatpak`-Stub in ein temporäres Verzeichnis vor den `PATH`. Es protokolliert seine Argumente und endet bei `install` mit `${STUB_RC:-0}`. Fälle:
  - Liste `# Kommentar`, Leerzeile, `org.a.A`, `org.b.B` → protokolliert wird genau `install -y --system flathub org.a.A org.b.B`; Marker vorhanden.
  - Liste fehlt → Exit ≠ 0, kein Marker, kein `install`.
  - Liste nur mit Kommentaren → Exit ≠ 0, kein Marker, kein `install`.
  - `STUB_RC=1` → Exit ≠ 0, kein Marker.
  - Beide echten Listen: keine doppelten IDs; weder `io.github.alainm23.planify` noch `org.gnome.World.Iotas`.
- [ ] **Step 3:** `bash tests/test-firstboot.sh` → schlägt fehl (Listen fehlen).
- [ ] **Step 4: Listen anlegen.**
  - Beide: `com.github.marhkb.Pods`, `com.github.tchx84.Flatseal`, `io.github.linx_systems.ClamUI`, `org.onlyoffice.desktopeditors`, `io.github.seadve.Kooha`, `com.obsproject.Studio`, `com.obsproject.Studio.Plugin.GStreamerVaapi`, `com.obsproject.Studio.Plugin.Gstreamer`, `de.wwwtech.gitte`
  - Nur Silverblue: `com.mattjakeman.ExtensionManager`, `io.github.kolunmi.Bazaar`, `org.gnome.Evolution`, `org.gnome.World.Secrets`, `io.github.swordpuffin.rewaita`
  - Nur Kinoite: `org.keepassxc.KeePassXC`
- [ ] **Step 5: Skript umstellen.** Kommentare und Leerzeilen filtern, IDs in ein Array lesen, bei leerem Array mit Meldung auf stderr und Exit 1 abbrechen. `set -euo pipefail` und das Anlegen des Flathub-Remotes bleiben.
- [ ] **Step 6:** `bash tests/test-firstboot.sh` → alle Fälle bestanden.
- [ ] **Step 7: Commit** „Firstboot: Flatpaks aus Liste je Desktop lesen“.

### Task 2: Mehrstufige `Containerfile.base`

**Files:** Create `tests/check-image.sh`; Modify `Containerfile.base`; Move `etc/skel/.config/gtk-3.0`, `etc/skel/.config/gtk-4.0`, `etc/skel/.local` → `desktop/silverblue/etc/skel/…` (mit `git mv`)

**Interfaces:**
- Consumes: `desktop/<name>/flatpaks.list` aus Task 1.
- Produces: Build-Arg `DESKTOP` (`silverblue`|`kinoite`); lokale Images `localhost/lia-workstation:44`, `localhost/lia-kinoite-workstation:{44,45}`; `tests/check-image.sh <image> <silverblue|kinoite> <base|office|developer>`, Exit 0 = in Ordnung.

- [ ] **Step 1: Prüfskript schreiben.** Es startet einmal `podman run --rm` und meldet jede Abweichung einzeln:
  - Alle: `VARIANT_ID` aus `/etc/os-release` gleich dem Desktop; installiert sind `starship kitty zsh vlc ffmpeg libreoffice-writer nextcloud-client`; aktiviert sind `lia-firstboot.service`, `rpm-ostreed-automatic.timer`, `clamd@scan.service`, `clamav-freshclam.service`; `/usr/share/icons/Tela-circle` und `/etc/skel/.zshrc` existieren; `/usr/share/lia/flatpaks.list` entspricht der Datei im Repo.
  - Silverblue: `gnome-shell` und `gnome-tweaks` installiert; Extensions `dash-to-panel@jderose9.github.com`, `AlphabeticalAppGrid@stuarthayhurst`, `appindicatorsupport@rgcjonas.gmail.com`, `clipboard-indicator@tudmotu.com`, `pop-shell@system76.com` vorhanden; `/etc/skel/.config/gtk-4.0/gtk.css` existiert.
  - Kinoite: `gnome-shell mutter gdm gnome-tweaks` **nicht** installiert; `plasma-discover kontact kmail korganizer kaddressbook kdepim-runtime kdepim-addons libreoffice-kf6 nextcloud-client-dolphin` installiert; `plasmalogin.service` aktiviert; `/etc/skel/.config/gtk-3.0`, `/etc/skel/.config/gtk-4.0`, `/etc/skel/.local/share/themes/rewaita` und `/usr/share/gnome-shell/extensions` existieren nicht.
  - `office`: zusätzlich `hledger`; `developer`: zusätzlich `code claude-desktop virt-manager dotnet-sdk-10.0`.
- [ ] **Step 2:** `bash tests/check-image.sh quay.io/fedora/fedora-kinoite:44 kinoite base` → schlägt fehl (LIA-Pakete fehlen).
- [ ] **Step 3: Containerfile umbauen.** Stufen wie in der Spec:
  - `common`: ClamAV, Multimedia, Starship, Netbird-Repo, Paketliste ohne `gnome-tweaks`, `gnome-shell-extension-pop-shell`, `gnome-shell-extension-user-theme`; MS-Fonts; Tela-Icons als eigener `RUN` ohne Zusatzpakete (`git-core` und `gtk-update-icon-cache` sind in Kinoite enthalten); LibreOffice; Nerd-Fonts; gemeinsames `etc/skel`; sysctl.
  - `desktop-silverblue`: die drei GNOME-Pakete; Extension-Build samt Patch, Installation und Entfernen der Entwicklungswerkzeuge; `desktop/silverblue/etc/skel/` → `/etc/skel/`; Liste → `/usr/share/lia/flatpaks.list`.
  - `desktop-kinoite`: `kontact kmail korganizer kaddressbook kdepim-runtime kdepim-addons libreoffice-kf6 nextcloud-client-dolphin`; Liste → `/usr/share/lia/flatpaks.list`.
  - `FROM desktop-${DESKTOP}`: rpm-ostreed.conf, Firstboot, ClamAV-Dateien, `systemctl enable`.
- [ ] **Step 4: Parallel bauen.** `podman build --pull=newer -f Containerfile.base --build-arg DESKTOP=<d> -t <image>:44 .` für beide Desktops; danach Kinoite mit `FEDORA_VERSION=45`.
- [ ] **Step 5:** `check-image.sh` für alle drei Images → Exit 0.
- [ ] **Step 6: Silverblue vergleichen.** Zwischen `lia-baseline:44` und `lia-workstation:44` jeweils sortiert vergleichen: `rpm -qa`, `find /etc/skel`, `ls /usr/share/gnome-shell/extensions`, `ls /usr/share/icons`, `systemctl list-unit-files --state=enabled`. Erwartet: keine Unterschiede. Reine Versionsunterschiede durch zwischenzeitliche Fedora-Updates sind in Ordnung; fehlende oder zusätzliche Pakete werden behoben.
- [ ] **Step 7: Commit** „Basis-Image mehrstufig: Silverblue und Kinoite“.

### Task 3: Office und Developer auf wählbarer Basis

**Files:** Modify `Containerfile.office:1-3`, `Containerfile.developer:1-3`

**Interfaces:**
- Consumes: lokale Images und `check-image.sh` aus Task 2.
- Produces: Build-Arg `BASE_IMAGE`, Standard `ghcr.io/pwfraley/lia-workstation`; `FROM ${BASE_IMAGE}:${FEDORA_VERSION}`.

- [ ] **Step 1:** In beiden Dateien `ARG BASE_IMAGE` vor dem `FROM` ergänzen und verwenden. Paketlisten bleiben unverändert.
- [ ] **Step 2: Parallel bauen** mit `--build-arg BASE_IMAGE=localhost/lia-kinoite-workstation` als `localhost/lia-kinoite-office-workstation:44` und `localhost/lia-kinoite-developer-workstation:44`.
- [ ] **Step 3:** `check-image.sh … kinoite office` und `… kinoite developer` → Exit 0. Die `VARIANT_ID`-Prüfung deckt eine falsche Basis auf.
- [ ] **Step 4: Commit** „Office und Developer: Basis-Image wählbar“.

### Task 4: CI-Matrix

**Files:** Modify `.github/workflows/build-images.yml`

**Interfaces:**
- Consumes: `DESKTOP`, `BASE_IMAGE`, `FEDORA_VERSION`.

- [ ] **Step 1: Matrix.**

```yaml
matrix:
  desktop: [silverblue, kinoite]
  version: ["44", "45"]
  include:
    - { version: "44", channel: stable }
    - { version: "45", channel: testing }
    - { desktop: silverblue, prefix: lia }
    - { desktop: kinoite, prefix: lia-kinoite }
```

- [ ] **Step 2: Schritte anpassen.** Tags `ghcr.io/pwfraley/${{ matrix.prefix }}-workstation`, `…-office-workstation`, `…-developer-workstation`, jeweils `:<version>` und `:<channel>`. Basis erhält `DESKTOP`, die anderen `BASE_IMAGE=ghcr.io/pwfraley/${{ matrix.prefix }}-workstation`. Cache-Scopes `<edition>-<desktop>-<version>`. Jobname enthält den Desktop; Kommentar zum Versionswechsel anpassen. `fail-fast: false` und `continue-on-error` bleiben.
- [ ] **Step 3: Prüfen.** `podman run --rm -v "$PWD:/repo:ro" -w /repo docker.io/rhysd/actionlint:latest` → keine Meldungen.
- [ ] **Step 4: Commit** „CI: Kinoite-Editionen bauen“.

### Task 5: Dokumentation

**Files:** Modify `README.md`, `CLAUDE.md`, `AGENTS.md`

- [ ] **Step 1: README.** Abschnitt „Basis“ nennt beide Desktops. Tabelle aller sechs Images; Installationsbefehl für die drei Kinoite-Editionen (`rpm-ostree rebase ostree-unverified-registry:ghcr.io/pwfraley/lia-kinoite-…:stable`). Hinweis: Kinoite für Neuinstallationen, weil beim Rebase GNOME-Einstellungen im Home bleiben und der Erststart nicht erneut läuft.
- [ ] **Step 2: CLAUDE.md und AGENTS.md** inhaltsgleich ergänzen: Stufen, `DESKTOP`, `BASE_IMAGE`, `desktop/<name>/`, Build-Befehle für Kinoite, beide Testskripte. Den Satz „There are no lint or test commands“ ersetzen.
- [ ] **Step 3:** `diff CLAUDE.md AGENTS.md` → nur die bisherigen Unterschiede in Zeile 1 und 3.
- [ ] **Step 4: Commit** „Doku: Kinoite-Editionen“.

### Task 6: Veröffentlichen und Boot-Test (mit dem Nutzer)

- [ ] **Step 1:** Ergebnisse vorlegen und OK für Merge nach `main` und Push einholen. Der Push startet die CI und veröffentlicht die Images.
- [ ] **Step 2:** CI-Lauf prüfen: alle vier Jobs, Laufzeit und Speicherplatz. Bei „no space left on device“ vor dem Build nicht benötigte Toolchains auf dem Runner löschen.
- [ ] **Step 3 (Nutzer):** Die drei neuen GHCR-Pakete auf „public“ stellen, falls nötig.
- [ ] **Step 4 (Nutzer):** Frische Kinoite-VM auf `lia-kinoite-workstation:stable` rebasen: Anmeldung klappt, Flatpaks werden installiert, Discover startet, Kontact synchronisiert Kalender, Aufgaben und Kontakte mit der Nextcloud.
- [ ] **Step 5:** Vergleichs-Worktree und die eigenen Testimages nach Rückfrage entfernen.
