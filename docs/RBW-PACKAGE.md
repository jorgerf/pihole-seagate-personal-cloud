# Seagate Personal Cloud RBW package

This repo can produce a `.rbw` app package for Seagate Personal Cloud (the same package format used by apps like Plex for this device).

## What the package does

- Installs an app named **Pi-hole** (`com.jorgerf.pihole`).
- Provides a start/stop script at `/etc/rc.local` inside the app.
- Uses `/data/pihole` for persistent config/data.
- Exposes the admin UI port (default `8088`) as `WEB_UI`.

## Important limitation

The RBW **does not include Pi-hole binaries** by default because this target requires binaries compatible with:
- ARMv7 (Marvell Armada 370)
- **glibc 2.15**

You must provide:
- `pihole-FTL` (ARMv7, glibc <= 2.15)
- `php-cgi` (ARMv7, glibc <= 2.15) for the full Admin UI

Place them on the NAS after install into:
- `/opt/pihole/bin/pihole-FTL`
- `/opt/pihole/bin/php-cgi`

(Or include them in `rbw/content/opt/pihole/bin/` before building the RBW.)

## Build the .rbw (WSL/Linux)

```bash
cd /mnt/c/Users/<you>/Documents/Proyecto\ predeterminado/pihole-seagate-personal-cloud
bash rbw/build/build-rbw.sh
```

Output: `build/out/pihole-seagate-personal-cloud-<version>-armv7.rbw`

## Install on the NAS

1. Open the Seagate Personal Cloud device manager UI.
2. Go to the App Manager / install app from file (sideload).
3. Upload the generated `.rbw`.
4. After install, SSH into the NAS and copy binaries into `/opt/pihole/bin/`.
5. Copy Pi-hole AdminLTE web assets to `/data/pihole/www/admin/` and config to `/data/pihole/etc/` (see `docs/INSTALL.md`).
6. Start/restart the app from the NAS UI or run `/etc/rc.local restart` inside the app context.

## Package format (based on Plex RBW)

Observed structure:
- outer tar: `content.tar.gz`, `package.json`, `package-extra.json`, `resources/`, `scripts/`, `version`
- `content.tar.gz` contains the filesystem payload (`opt/`, `etc/rc.local`, `data/`, etc.)
- `package.json` contains metadata, ports, `startup_mode`, and SHA1 checksum of `content.tar.gz`

This repo reproduces that structure for Pi-hole.
