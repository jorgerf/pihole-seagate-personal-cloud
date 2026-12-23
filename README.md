# Pi-hole for Seagate Personal Cloud (experimental port)

This repository is an **experimental, unofficial** packaging/porting effort to run **Pi-hole (full, with web UI)** on the **Seagate Personal Cloud** (Marvell Armada 370, ARMv7).

> Not supported by Pi-hole or Seagate. Use at your own risk. This NAS is EOL and its firmware is a proprietary embedded Linux; a wrong change can break DNS or the device.

## Target device (confirmed)

- Device: Seagate Personal Cloud
- CPU: Marvell Armada 370, `armv7l` (ARMv7)
- Kernel: `3.10.72` (2019 build)
- Userspace: glibc `2.15` (`ld-linux.so.3`), BusyBox
- Init: `initng` (no systemd)
- Available tools: `bash`, `lighttpd`, `sqlite3`, `curl`, `wget`, `cron/crond`
- Missing for stock Pi-hole: `php`/`php-cgi`, `dnsmasq` (FTL provides DNS), Pi-hole installer assumptions (Debian-like layout)

## Key finding: Pi-hole v6 avoids the glibc 2.15 / PHP problem

The official **pihole-FTL v6.9.1 ARMv7** release binary (`pihole-FTL-armv7`) is **static-pie linked**: no dynamic libraries, no `GLIBC_*` version requirements. It includes its **own web server (CivetWeb) and API**, so **PHP and lighttpd are not needed**. The static Admin UI files (`*.lp`, JS/CSS, vendor assets) come from the official `pi-hole/web` v6.6.2 release and are served from `/var/www/html/admin` inside the chroot.

The RBW package bundles both pinned upstream artifacts (SHA256-verified by `rbw/build/fetch-ftl.sh` and `rbw/build/fetch-web.sh`) and runs inside Rainbow's chroot over the `trusty-lamp` rootfs.

The package is self-contained: a pre-built `gravity.db` (official Pi-hole v6 schema + initial blocklist of 6 ad domains) is bundled in `/opt/pihole/share/gravity.db` and copied to `/data/pihole/etc/pihole/gravity.db` on install/start. DNS listens on port 53 and the web UI on port 8088 at `/admin/`.

## Repository layout

- `docs/` device notes, architecture, upstream/source policy, RBW packaging
- `build/` build scripts (cross-compile FTL, package artifacts)
- `install/` on-device manual install script (alternative to RBW)
- `overlay/` config templates (`lighttpd`, initng, pihole, php.ini)
- `rbw/` Seagate Personal Cloud `.rbw` app package skeleton + build script
- `scripts/` helper scripts (start/stop, watchdog, rollback)

## RBW app package (Seagate Personal Cloud)

The `.rbw` package installs like Plex (App Manager install from file). Since v0.2.1 it bundles the official static ARMv7 `pihole-FTL` v6.9.1 binary **and** the official `pi-hole/web` v6.6.2 Admin UI assets.

```bash
# from WSL (Ubuntu) in this repo
bash rbw/build/build-rbw.sh
```

Output: `./pihole-segate-personal-cloud-0.2.5-armv7.rbw` (same folder where you run the command). Use `OUT_DIR=/ruta bash rbw/build/build-rbw.sh` for another destination.

- Web UI: `http://<NAS>:8088/admin/`
- DNS: `<NAS>:53`
- Config: `/etc/pihole/pihole.toml` inside the chroot (installed from `rbw/content/etc/pihole/pihole.toml`)
- Persistent data: `/data/pihole` inside the chroot = `<app>.data/` on the host
- Uninstall (`pre-remove` script) removes gravity.db, logs, runtime and config.

Pasos detallados: **`docs/RBW-PACKAGE.md`**.

## Status

- `.rbw` installs and starts via Rainbow (`depends: com.ubuntu.trusty-lamp-1.0`, `com.nasos.unicorn_api-7.0.0`), official Pi-hole icon.
- Official static-pie `pihole-FTL` v6.9.1 ARMv7 + official `pi-hole/web` v6.6.2 Admin UI assets bundled (no PHP/lighttpd needed). FTL confirmed running on kernel 3.10.72 (`v6.9.1`).
- Admin UI loads at `http://<NAS>:8088/admin/`; DNS on port 53; blocking works via the pre-built gravity.db (6 initial ad domains).

Older docs (`docs/ARCHITECTURE.md`, `docs/INSTALL.md`, `build/`) describe the initial v5/manual-install approach (PHP + lighttpd + cross-compile) kept for reference.

## Quick start (developer machine, WSL)

```bash
# from WSL (Ubuntu) in this repo
bash rbw/build/build-rbw.sh
```

See `docs/RBW-PACKAGE.md` for install/verification and `docs/INSTALL.md` for the alternative manual install.

## Upstream source / why this is not a fork

Pi-hole is split across multiple repos (FTL, web, core scripts) with coupled versions. This repo is an adaptation/packaging layer, not a fork of those codebases. See `docs/UPSTREAM.md` for the exact upstream sources and version-pinning guidance.

## Safety notes

- Back up your NAS config before changing DNS/web services.
- Do not expose the admin UI to the internet.
- Prefer running Pi-hole on a supported device (Raspberry Pi/mini PC/VM/Docker) and point the router DNS there. This repo exists for users who specifically want to attempt a NAS port.

## License

This project's original scripts/config/templates are MIT-licensed (see `LICENSE`). Pi-hole upstream components retain their upstream licenses when downloaded/built/bundled.
