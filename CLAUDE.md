# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

LIA-Workstation is a custom Linux distribution based on **Fedora Silverblue** (GNOME) and **Fedora Kinoite** (KDE Plasma), both ostree-based immutable desktops, currently built for Fedora 44 (stable) and 45 (testing). The project produces three container image editions, each layering on top of the previous:

1. **Base** (`Containerfile.base`) — built from `quay.io/fedora/fedora-${DESKTOP}:${FEDORA_VERSION}`; installs common tools (zsh, neovim, kitty, chromium, distrobox, netbird, stow, nextcloud-client, nerd-fonts, MS Core Fonts, Tela-circle icons)
2. **Office** (`Containerfile.office`) — inherits from the published base image; adds LibreOffice suite + google-inter-fonts
3. **Developer** (`Containerfile.developer`) — inherits from the published base image; currently identical to Office (needs dev tooling added)

The published base images are `ghcr.io/pwfraley/lia-workstation` (Silverblue) and `ghcr.io/pwfraley/lia-kinoite-workstation` (Kinoite). The other editions follow the same pattern: `lia-[kinoite-]office-workstation`, `lia-[kinoite-]developer-workstation`.

## Desktops (Silverblue / Kinoite)

- `Containerfile.base` is multi-stage: `common` → `desktop-silverblue` or `desktop-kinoite` → final stage. The build arg `DESKTOP` (`silverblue` by default, or `kinoite`) selects the stage; the other one is not built.
- Anything both desktops need goes into `common` or the final stage. GNOME-only things (extensions, GTK theme) belong in `desktop-silverblue`, KDE-only things in `desktop-kinoite`. Kinoite must not pull in `gnome-shell`.
- Desktop-specific files live in `desktop/<name>/`. `flatpaks.list` there is installed as `/usr/share/lia/flatpaks.list` and read by `lia-firstboot.sh`.
- Office/Developer select their base with the build arg `BASE_IMAGE`.

## Fedora Versions & Tags

- All Containerfiles take `ARG FEDORA_VERSION` (default `44`); Office/Developer inherit `${BASE_IMAGE}:${FEDORA_VERSION}` (default `ghcr.io/pwfraley/lia-workstation`).
- The CI matrix in `.github/workflows/build-images.yml` builds every combination of desktop and version on `main`. Each image is pushed as `:<version>` (e.g. `:44`) plus a moving channel tag `:stable` or `:testing`.
- Testing builds use `continue-on-error`, so they never block stable updates. Do not use a separate maintenance branch: scheduled workflows only run on the default branch.
- Version-specific differences go into `if [ "$FEDORA_VERSION" -ge 45 ]` guards (re-declare `ARG FEDORA_VERSION` after `FROM` to use it in `RUN`).

## Build Commands

Build a specific edition locally with podman:

```sh
# Base image
podman build -f Containerfile.base -t lia-workstation:44 .
podman build -f Containerfile.base --build-arg FEDORA_VERSION=45 -t lia-workstation:45 .

# Kinoite base image
podman build -f Containerfile.base --build-arg DESKTOP=kinoite -t lia-kinoite-workstation:44 .

# Office edition (requires the published base image to be accessible)
podman build -f Containerfile.office --build-arg FEDORA_VERSION=44 -t lia-office-workstation:44 .

# Developer edition
podman build -f Containerfile.developer --build-arg FEDORA_VERSION=44 -t lia-developer-workstation:44 .

# Office/Developer on a locally built Kinoite base
podman build -f Containerfile.office --build-arg BASE_IMAGE=localhost/lia-kinoite-workstation -t lia-kinoite-office-workstation:44 .
```

## Tests

```sh
# First-boot script and Flatpak lists (no container needed)
bash tests/test-firstboot.sh

# Contents of a built image: <image> <silverblue|kinoite> <base|office|developer>
bash tests/check-image.sh localhost/lia-kinoite-workstation:44 kinoite base
```

CI builds and pushes images via GitHub Actions; it does not run these tests.

## Key Architecture Notes

- **Layer discipline matters**: Each `RUN` layer in a Containerfile adds image size. Combine related installs and always pair `dnf5 install` with `&& dnf5 clean all` in the same `RUN` step. Downloaded artifacts (fonts, cloned repos) must be removed in the same layer they are created.
- **`rpm-ostree cleanup -a`** is run at the end of each Containerfile to keep the ostree boot state consistent — keep this as the final step.
- **`systemctl enable` calls** inside the base image configure services that activate on first boot of the installed system (e.g., `netbird`, `rpm-ostreed-automatic.timer`).
- The Developer edition currently duplicates the Office edition's package list — it needs to be differentiated with actual development packages.
- Comments and documentation in this repo are in **German**.
