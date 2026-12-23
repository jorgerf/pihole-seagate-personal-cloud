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
cd /path/to/pihole-seagate-personal-cloud
bash rbw/build/build-rbw.sh
```

Output: `./pihole-seagate-personal-cloud-<version>-armv7.rbw` (raíz del repo, la misma carpeta donde ejecutas el comando).

Si quieres otro destino:

```bash
OUT_DIR=/ruta/destino bash rbw/build/build-rbw.sh
```

## Install on the NAS (step by step, test first)

> **No, it is not "just install it like Plex" for a working Pi-hole.** The `.rbw` installs the same way (sideload), but this package is currently a **skeleton**: it does **not** include `pihole-FTL` or `php-cgi` binaries (they must be built for ARMv7 + glibc 2.15) nor the Pi-hole AdminLTE web assets. Installing the RBW now is useful to validate packaging/install on your NAS.

### Phase 1 — Install the package (same as Plex)

1. Build the RBW (on WSL) or use the one already built locally:
   ```bash
   bash rbw/build/build-rbw.sh
   # output: ./pihole-seagate-personal-cloud-0.1.0-armv7.rbw (raíz del repo)
   ```
2. Open the Seagate Personal Cloud web manager UI.
3. Go to **App Manager** → install app manually / from file (sideload).
4. Upload `pihole-seagate-personal-cloud-0.1.0-armv7.rbw`.
5. Confirm the app appears as **Pi-hole** (publisher: jorgerf unofficial).

### Phase 2 — Verify the skeleton installed (SSH)

SSH into the NAS as root and check:

```sh
ls -la /opt/pihole/
ls -la /opt/pihole/etc/rc.local
ls -la /data/pihole/
ls -la /data/pihole/etc/pihole/setupVars.conf
cat /data/pihole/var/log/app.log
```

Expected: app files exist under `/opt/pihole`, persistent data/config under `/data/pihole`. `app.log` will mention missing binaries (this is expected at this stage).

You can also test the control script manually:

```sh
/opt/pihole/etc/rc.local start
/opt/pihole/etc/rc.local stop
```

### Phase 3 — Provide the missing components (required for real functionality)

These must be compatible with **ARMv7 (armv7l) + glibc 2.15** (see `docs/DEVICE.md`).

1. **pihole-FTL binary** (DNS engine)
   - Build with `build/build-ftl-armv7-glibc215.sh` using a glibc-2.15-compatible ARM toolchain, or supply a compatible binary.
   - Copy to NAS: `/opt/pihole/bin/pihole-FTL` and `chmod +x` it.
2. **php-cgi binary** (needed for full Admin UI)
   - Build/provide a compatible `php-cgi` (with sqlite3/pdo_sqlite/json/session/ctype/filter extensions).
   - Copy to NAS: `/opt/pihole/bin/php-cgi` and `chmod +x` it.
3. **Pi-hole AdminLTE web UI** (from upstream https://github.com/pi-hole/web, pinned version)
   - Copy web files to: `/data/pihole/www/admin/`
4. **Pi-hole scripts** (from upstream https://github.com/pi-hole/pi-hole, pinned version)
   - Copy/adapt to: `/data/pihole/scripts/` (scripts may need path/initng adaptation).
5. **Config**
   - Edit `/data/pihole/etc/pihole/setupVars.conf` (set `PIHOLE_INTERFACE`, upstream DNS).
   - Check `/data/pihole/etc/lighttpd.pihole.conf` (UI port, default 8088).
   - Check `/data/pihole/etc/php.ini`.

### Phase 4 — Start and test (before touching router DNS)

```sh
# Start
/opt/pihole/etc/rc.local start

# Check processes/logs
ps | grep -E 'pihole-FTL|lighttpd|php-cgi'
tail -n 50 /data/pihole/var/log/pihole-FTL.log
tail -n 50 /data/pihole/var/log/lighttpd-error.log

# Test DNS locally on the NAS (adjust port/command to your FTL build)
dig @127.0.0.1 example.com
# or
nslookup example.com 127.0.0.1

# Test admin UI from your PC
# http://<NAS_IP>:8088/admin/
```

Only after DNS works locally on the NAS, change your router/clients DNS to the NAS IP. Keep a rollback: revert router DNS if something fails.

### Phase 5 — Rollback / uninstall

- In the NAS App Manager, stop/remove the Pi-hole app (like any other app).
- Or manually: `/opt/pihole/etc/rc.local stop`
- Revert router DNS to previous resolver.
- App data remains in `/data/pihole` unless you remove it manually.

## How Rainbow installs a package (important)

Rainbow does **not** run your app directly on the host root. It creates a directory per app (e.g. `/media/internal_1/rainbow/pihole-<hash>`), mounts `/proc`, `/sys`, `/dev/pts`, `/sys/fs/cgroup` and `<app>.data` on `/data`, and extracts the **root filesystem of the dependencies listed in `depends`** into the app's `.rw` layer. Then it runs inside a **chroot**:

1. `/bin/sh -e /scripts/pre-install`
2. `/etc/rc.local start` (or `stop`)
3. `/bin/sh -e /scripts/post-install`, etc.

Therefore `depends` **must include a base rootfs package** providing `/bin/sh`, `/bin/bash`, libc, etc. The known-good combination on this NAS (from the Plex package) is:

```json
"depends": [
  "com.ubuntu.trusty-lamp-1.0",
  "com.nasos.unicorn_api-7.0.0"
]
```

`com.ubuntu.trusty-lamp-1.0` provides `/bin/sh` and `/bin/bash`; `com.nasos.unicorn_api-7.0.0` provides the NAS API. Without `com.ubuntu.trusty-lamp-1.0`, installation fails with `chroot: can't execute '/bin/sh': No such file or directory` and `INSTALL_ERROR`.

## App icons

The RBW uses `resources/icons/icon-20.png`, `icon-50.png`, `icon-80.png` (declared in `package-extra.json`). For this project they are generated from the **official Pi-hole favicon** (`pi-hole/web`, `img/favicons/android-chrome-192x192.png`, git blob `74da2e5dd84f1e25423519587659aaf7f07cc1cc`) by `rbw/build/fetch-official-icons.py`:

```bash
python3 rbw/build/fetch-official-icons.py
```

Rainbow copies these icons into `/var/lib/rainbow/resources/pihole-<hash>/icons/` and `/media/internal_1/rainbow/pihole-<hash>/resources/icons/` on install.

## Package format (based on Plex RBW)

Observed structure:
- outer tar: `content.tar.gz`, `package.json`, `package-extra.json`, `resources/`, `scripts/`, `version`
- `content.tar.gz` contains the filesystem payload (`opt/`, `etc/rc.local`, `data/`, etc.)
- `package.json` contains metadata, ports, `startup_mode`, and SHA1 checksum of `content.tar.gz`

This repo reproduces that structure for Pi-hole.
