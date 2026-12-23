# Upstream sources (Pi-hole)

This project is **not a fork** of Pi-hole source code. It is a packaging/adaptation layer (scripts, configs, build scaffolding) for running Pi-hole components on Seagate Personal Cloud firmware.

## Why not a fork?

Pi-hole is split across multiple upstream repositories, each with its own versioning/release cycle:

- **FTL (DNS engine / API):** https://github.com/pi-hole/FTL
- **Web Admin UI (AdminLTE):** https://github.com/pi-hole/web
- **Core scripts (`pihole`, gravity, etc.):** https://github.com/pi-hole/pi-hole

A single fork would not represent the full system. This port combines specific compatible versions of those components and adds device-specific packaging (Rainbow `.rbw` app package).

## What this repo contains

- Original start/stop scripts, config templates and RBW metadata for this NAS.
- `rbw/build/fetch-ftl.sh` and `rbw/build/fetch-web.sh`: SHA256-pinned fetchers for the official upstream artifacts.
- `rbw/build/build-rbw.sh`: reproducible `.rbw` builder with `root/root` permissions.
- Historical v5 / manual-install scaffolding (`build/`, `overlay/`, `install/`) kept for reference.

## Upstream artifacts used by the current RBW (v0.2.6)

| Component | Upstream | Pinned version | SHA256 |
|---|---|---|---|
| pihole-FTL (ARMv7 static-pie, DNS + CivetWeb + API) | https://github.com/pi-hole/FTL/releases/tag/v6.9.1 | `v6.9.1` (`pihole-FTL-armv7`) | `8f904043285c9efb0cea27dc25ed8434fe403df308c46c535b32f88207d958e0` |
| Admin Web UI assets (`*.lp`, JS/CSS, vendor) | https://github.com/pi-hole/web/releases/tag/v6.6.2 | `v6.6.2` | `5efa8fbefe5bcb88b0d96a1c713088ff111e4e201a9184d55ef673b34675973e` |
| Version pairing reference (Core scripts) | https://github.com/pi-hole/pi-hole/releases/tag/v6.7 | `v6.7` (used as FTL v6.9.1 compatibility reference; core scripts not bundled) | — |

## Version compatibility

FTL and web assets are version-coupled by Pi-hole releases. FTL v6.9.1 release notes specify Core v6.7; the matching `pi-hole/web` tag is v6.6.2. Keep these pins in sync when upgrading. When changing a pin, also update `rbw/content/etc/pihole/versions` (the component versions reported by the API/UI).

Pre-built `gravity.db`: official Pi-hole v6 schema (`advanced/Templates/gravity.db.sql` from the Pi-hole v6.7 repo) plus the initial blocklist of 6 ad domains; bundled at `/opt/pihole/share/gravity.db`.

## Licenses

- This repository's original scripts/templates: see `LICENSE` (MIT).
- Pi-hole upstream components keep their upstream licenses (EUPL-1.2 for the Pi-hole repos). `LICENSE` from `pi-hole/web` is included in the bundled UI assets. When you download/build/bundle upstream code or binaries, comply with those licenses and include the corresponding notices.
