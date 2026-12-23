# Pi-hole for Seagate Personal Cloud (experimental port)

This repository is an **experimental, unofficial** packaging/porting effort to run **Pi-hole (full, with web UI)** on the **Seagate Personal Cloud** (Marvell Armada 370, ARMv7).

> ⚠️ Not supported by Pi-hole or Seagate. Use at your own risk. This NAS is EOL and its firmware is a proprietary embedded Linux; a wrong change can break DNS or the device.

## Target device (confirmed)

- Device: Seagate Personal Cloud
- CPU: Marvell Armada 370, `armv7l` (ARMv7)
- Kernel: `3.10.72` (2019 build)
- Userspace: glibc `2.15` (`ld-linux.so.3`), BusyBox
- Init: `initng` (no systemd)
- Available tools: `bash`, `lighttpd`, `sqlite3`, `curl`, `wget`, `cron/crond`
- Missing for stock Pi-hole: `php`/`php-cgi`, `dnsmasq` (FTL provides DNS), Pi-hole installer assumptions (Debian-like layout)

## Why this is not a simple port

Pi-hole is a system of components, not a single binary:
- **pihole-FTL** (DNS + API) — needs an ARMv7 build compatible with **glibc 2.15** (official prebuilt binaries may require a newer glibc).
- **Web UI (AdminLTE) + API backend** — requires **PHP** behind `lighttpd`.
- **Installer/scripts** — assume a supported distro, `systemd`, and standard paths.
- **Boot integration** — must be wired into `initng` on this NAS.

## Recommended approach

1. Cross-compile `pihole-FTL` on a Linux x86_64 host (WSL2 works) using an ARMv7 toolchain targeting glibc 2.15 (or as close/compatible as possible).
2. Provide a compatible `php-cgi` (or a static build) for ARMv7/glibc 2.15.
3. Install Pi-hole files into a NAS-local prefix (default: `/media/internal_1/pihole`) to avoid filling the small root filesystem.
4. Configure `lighttpd` + `php-cgi` for the Admin UI.
5. Add an `initng` service to start FTL on boot.
6. Keep the stock NAS DNS/services intact where possible; bind Pi-hole carefully.

## Repository layout

- `docs/` — device notes, architecture, upstream/source policy, RBW packaging
- `build/` — build scripts (cross-compile FTL, package artifacts)
- `install/` — on-device manual install script (alternative to RBW)
- `overlay/` — config templates (`lighttpd`, initng, pihole, php.ini)
- `rbw/` — Seagate Personal Cloud `.rbw` app package skeleton + build script
- `scripts/` — helper scripts (start/stop, watchdog, rollback)

## RBW app package (Seagate Personal Cloud)

The repo includes a Seagate `.rbw` package skeleton (same format used by Plex for this NAS) so it can be installed as an app.

```bash
# from WSL (Ubuntu) in this repo
bash rbw/build/build-rbw.sh
```

Output: `./pihole-seagate-personal-cloud-0.1.0-armv7.rbw` (en la raíz del repo). Usa `OUT_DIR=/ruta bash rbw/build/build-rbw.sh` para otro destino.

### ¿Es como instalar el de Plex?

**Instalar el paquete sí** (mismo método: App Manager > instalar desde archivo / sideload del `.rbw`).  
**Hacer que Pi-hole funcione, no todavía**: este `.rbw` es un *esqueleto* de prueba. No incluye los binarios `pihole-FTL` ni `php-cgi` (deben compilarse para ARMv7 + glibc 2.15) ni los archivos web de AdminLTE. Por eso la instalación sirve para validar el paquete, pero faltan componentes para el servicio real.

Pasos detallados (fase de prueba y fases siguientes): **`docs/RBW-PACKAGE.md`**.

## Status

This repo currently provides the **porting plan, RBW package scaffold, build scaffolding, and install/config templates**. It does **not** ship Pi-hole/FTL/PHP binaries. You must build or supply compatible binaries for this exact target.

## Quick start (developer machine, WSL)

```bash
# from WSL (Ubuntu) in this repo
./build/build-ftl-armv7-glibc215.sh
```

Then either build/install the RBW package (`docs/RBW-PACKAGE.md`) or use the manual installer (`docs/INSTALL.md`).

## Upstream source / why this is not a fork

Pi-hole is split across multiple repos (FTL, web, core scripts) with coupled versions. This repo is an adaptation/packaging layer, not a fork of those codebases. See `docs/UPSTREAM.md` for the exact upstream sources and version-pinning guidance.

## Safety notes

- Back up your NAS config before changing DNS/web services.
- Do not expose the admin UI to the internet.
- Prefer running Pi-hole on a supported device (Raspberry Pi/mini PC/VM/Docker) and point the router DNS there. This repo exists for users who specifically want to attempt a NAS port.

## License

This project's original scripts/config/templates are MIT-licensed (see `LICENSE`). Pi-hole upstream components retain their upstream licenses when downloaded/built/bundled.
