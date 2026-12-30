# LIA-Workstation

Eine Linux Distribution für alle die nichts mit Computern am Hut haben. Einfach installieren und loslegen.

## Basis

Als Basis für die LIA-Workstation dient Fedora Silverblue (GNOME) oder Fedora Kinoite (KDE Plasma).

| Edition | Silverblue (GNOME) | Kinoite (KDE Plasma) |
|---|---|---|
| Basis | `lia-workstation` | `lia-kinoite-workstation` |
| Office | `lia-office-workstation` | `lia-kinoite-office-workstation` |
| Developer | `lia-developer-workstation` | `lia-kinoite-developer-workstation` |

## Kanäle (Tags)

Jede Edition wird in mehreren Tags veröffentlicht:

| Tag | Bedeutung |
|---|---|
| `:stable` | Empfohlen. Zeigt immer auf die aktuell stabile Fedora-Version (zur Zeit 44). Ein Wechsel auf eine neue Fedora-Version passiert automatisch mit einem normalen Update. |
| `:testing` | Die nächste Fedora-Version im Test (zur Zeit 45). Nur für Testrechner. |
| `:44`, `:45`, … | Feste Fedora-Version. Bleibt bis zum Ende der Fedora-Unterstützung bei dieser Version. |

Umstellen eines bestehenden Systems (z. B. von `:44` auf `:stable`):

```bash
rpm-ostree rebase ostree-unverified-registry:ghcr.io/pwfraley/lia-workstation:stable
```

## Editionen

### LIA-Workstation

Die LIA-Workstation ist ein Basis System für generelle Computer nutzung. Es enthält alles was man für die täglichen Aufgaben am Computer braucht.

#### Installation

```bash
rpm-ostree rebase ostree-unverified-registry:ghcr.io/pwfraley/lia-workstation:stable
```

### LIA-Office-Workstation

Die LIA-Office-Workstation ist optimiert für die Nutzung als einfacher Bürorechner. Zusätzlich zu der in LIA-Workstation installierten Software sind hier noch Anwendungen dabei die Sie im Büroalltag benötigen.

#### Installation

```bash
rpm-ostree rebase ostree-unverified-registry:ghcr.io/pwfraley/lia-office-workstation:stable
```

### LIA-Developer-Workstation

Die LIA-Developer-Workstation richtet sich an Software-Developer. Sie enthält die wichtigsten Tools um Software mit Linux zu entwickeln, egal ob Desktop- oder Webanwendungen. Alles was man zur Softwareentwicklung braucht ist mit an Board.

#### Installation

```bash
rpm-ostree rebase ostree-unverified-registry:ghcr.io/pwfraley/lia-developer-workstation:stable
```

### LIA-Kinoite-Editionen (KDE Plasma)

Alle drei Editionen gibt es auch mit KDE Plasma statt GNOME. Der Funktionsumfang ist derselbe, nur die Desktop-Programme unterscheiden sich:

| Aufgabe | Silverblue (GNOME) | Kinoite (KDE) |
|---|---|---|
| Programme installieren | Bazaar | Discover |
| Mail, Kalender, Aufgaben, Kontakte | Evolution | Kontact |
| Passwörter | Secrets | KeePassXC |

#### Installation

Ausgehend von einer frischen Fedora-Kinoite-Installation **einen** der Befehle ausführen:

```bash
# Basis
rpm-ostree rebase ostree-unverified-registry:ghcr.io/pwfraley/lia-kinoite-workstation:stable
# Office
rpm-ostree rebase ostree-unverified-registry:ghcr.io/pwfraley/lia-kinoite-office-workstation:stable
# Developer
rpm-ostree rebase ostree-unverified-registry:ghcr.io/pwfraley/lia-kinoite-developer-workstation:stable
```

Eine bestehende Silverblue-Installation lässt sich ebenfalls umstellen, siehe [Zwischen Silverblue und Kinoite wechseln](#zwischen-silverblue-und-kinoite-wechseln).

## Zwischen Silverblue und Kinoite wechseln

Ein bestehendes System lässt sich in beide Richtungen umstellen. Am saubersten ist eine Neuinstallation, denn beim Wechsel bleiben die Einstellungen des alten Desktops im Benutzerverzeichnis zurück. Dateien, Benutzer, WLAN-Verbindungen, Flatpaks und zusätzlich mit `rpm-ostree` installierte Pakete bleiben erhalten.

### Vorbereitung

1. Benutzerverzeichnis sichern.
2. In Chromium gespeicherte Passwörter exportieren. GNOME und KDE verwenden unterschiedliche Passwortspeicher, deshalb sind sie nach dem Wechsel eventuell nicht mehr lesbar. Die Exportdatei ist unverschlüsselt und sollte nach dem Import gelöscht werden.
3. Mit `rpm-ostree status` prüfen:
   - Zusätzlich installierte Pakete, die zum alten Desktop gehören (z. B. GNOME-Erweiterungen), vorher mit `rpm-ostree uninstall <paket>` entfernen und neu starten.
   - Das laufende System (mit `●` markiert) muss ganz oben stehen. Sonst zuerst neu starten.
4. Das laufende System festhalten, damit es als Rückweg erhalten bleibt:

```bash
sudo ostree admin pin 0
```

### Von Silverblue zu Kinoite

```bash
rpm-ostree rebase ostree-unverified-registry:ghcr.io/pwfraley/lia-kinoite-workstation:stable
systemctl reboot
```

Für die anderen Editionen `lia-kinoite-office-workstation` oder `lia-kinoite-developer-workstation` verwenden. Wer eine feste Version wie `:44` nutzt, gibt diese statt `:stable` an.

Die Programme für den ersten Start werden nicht erneut installiert. KeePassXC deshalb von Hand nachinstallieren:

```bash
flatpak install --system flathub org.keepassxc.KeePassXC
```

Discover und Kontact sind bereits enthalten. Konten und Daten aus Evolution werden nicht in Kontact übernommen. Nicht mehr benötigte GNOME-Programme können entfernt werden, Evolution und Secrets erst, wenn alle Daten übertragen sind:

```bash
flatpak uninstall --system com.mattjakeman.ExtensionManager io.github.swordpuffin.rewaita io.github.kolunmi.Bazaar
flatpak uninstall --system org.gnome.Evolution org.gnome.World.Secrets
```

Sehen GTK-Programme unter KDE unpassend aus, liegt das am GNOME-Theme im Benutzerverzeichnis. Dann `~/.config/gtk-3.0` und `~/.config/gtk-4.0` umbenennen und neu anmelden.

### Von Kinoite zu Silverblue

```bash
rpm-ostree rebase ostree-unverified-registry:ghcr.io/pwfraley/lia-workstation:stable
systemctl reboot
```

Für die anderen Editionen `lia-office-workstation` oder `lia-developer-workstation` verwenden. Wer eine feste Version wie `:44` nutzt, gibt diese statt `:stable` an.

Auch hier werden die Programme für den ersten Start nicht erneut installiert. Die GNOME-Programme deshalb von Hand nachinstallieren:

```bash
flatpak install --system flathub com.mattjakeman.ExtensionManager io.github.kolunmi.Bazaar \
    io.github.swordpuffin.rewaita org.gnome.Evolution org.gnome.World.Secrets
```

Kontact und Discover gehören zum Kinoite-Image und sind danach nicht mehr vorhanden. Konten und Daten aus Kontact werden nicht in Evolution übernommen, wichtige Daten also vorher exportieren oder mit einem Server wie Nextcloud abgleichen. Eine KeePassXC-Datenbank (`.kdbx`) lässt sich in der Regel auch mit Secrets öffnen; KeePassXC kann aber auch installiert bleiben.

Benutzer, die unter Kinoite angelegt wurden, haben das GTK-Theme der LIA-Workstation nicht. Es lässt sich übernehmen, ohne vorhandene Dateien zu überschreiben:

```bash
mkdir -p ~/.config ~/.local/share
cp -rn /etc/skel/.config/gtk-3.0 /etc/skel/.config/gtk-4.0 ~/.config/
cp -rn /etc/skel/.local/share/themes ~/.local/share/
```

### Zurück zum vorherigen System

Im Bootmenü den alten Eintrag wählen oder direkt nach dem Wechsel:

```bash
rpm-ostree rollback
systemctl reboot
```

Änderungen im Benutzerverzeichnis werden dadurch nicht rückgängig gemacht.

Läuft alles wie gewünscht, das festgehaltene System wieder freigeben. `<nummer>` ist seine Position in `rpm-ostree status`, von oben ab 0 gezählt:

```bash
sudo ostree admin pin --unpin <nummer>
```
