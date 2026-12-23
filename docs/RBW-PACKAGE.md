# Seagate Personal Cloud RBW package

This repo can produce a `.rbw` app package for Seagate Personal Cloud (the same package format used by apps like Plex for this device).

## What the package does

- Installs an app named **Pi-hole** (`com.jorgerf.pihole`).
- Provides a start/stop script at `/etc/rc.local` inside the app.
- Uses `/data/pihole` for persistent config/data.
- Exposes the admin UI port (8088) as `WEB_UI`.
- Bundles a pre-built `gravity.db` (official Pi-hole v6 schema + initial blocklist) so no manual DB population is needed.
- Ships `/etc/pihole/versions` with the bundled component versions, so FTL's version API does not log missing-file warnings.

## Official components bundled (v0.2.5+)

- `rbw/build/fetch-ftl.sh` downloads and SHA256-verifies the official **`pihole-FTL-armv7` v6.9.1** release from `pi-hole/FTL`:
  - ELF32 ARM EABI5 hard-float, **static-pie linked** (no `NEEDED` libraries, no `GLIBC_*` version requirement; works on kernel 3.10.72 despite host glibc 2.15 / chroot glibc 2.19).
  - Provides DNS (embedded dnsmasq), the CivetWeb web server and the v6 API.
- `rbw/build/fetch-web.sh` downloads and SHA256-verifies the official **`pi-hole/web` v6.6.2** Admin UI assets (`*.lp`, JS/CSS, images, vendor) into `/var/www/html/admin` inside the chroot. **FTL v6 does not embed the static UI files**: without them CivetWeb returns `Error 404: Not Found`.
- Pre-built `gravity.db` (official Pi-hole v6 schema + initial blocklist of 6 ad domains) at `/opt/pihole/share/gravity.db`.
- **No PHP, no php-cgi, no lighttpd needed.**

Config lives at `/etc/pihole/pihole.toml` inside the chroot (from `rbw/content/etc/pihole/pihole.toml`); persistent DB/logs live under `/data/pihole` (= `<app>.data/` on the host).

Default ports:
- Web UI: **8088** (`http://<NAS_IP>:8088/admin/`)
- DNS: **53** (set via `[dns] port = 53` in the config)

## Build the .rbw (WSL/Linux)

```bash
cd /path/to/pihole-segate-personal-cloud
bash rbw/build/build-rbw.sh
```

Output: `./pihole-segate-personal-cloud-<version>-armv7.rbw` (same folder as the command).

If you want another destination:

```bash
OUT_DIR=/ruta/destino bash rbw/build/build-rbw.sh
```

## Install on the NAS (step by step, test first)

### Phase 1 -- Install the package (same as Plex)

1. Build the RBW on WSL (downloads and verifies `pihole-FTL-armv7` v6.9.1):
   ```bash
   bash rbw/build/build-rbw.sh
   # output: ./pihole-segate-personal-cloud-0.2.7-armv7.rbw (same folder as the command)
   ```
2. Open the Seagate Personal Cloud web manager UI.
3. Go to **App Manager** install app manually / from file (sideload).
4. Upload `pihole-seagate-personal-cloud-0.2.7-armv7.rbw`.

Optional pre-check of the static binary on the NAS before installing:

```sh
chmod +x /tmp/pihole-FTL-armv7 && /tmp/pihole-FTL-armv7 --version
```

### Phase 2 -- Verify FTL is running (via chroot)

```sh
APP=/media/internal_1/rainbow/pihole-<hash>
DATA=/media/internal_1/rainbow/pihole-<hash>.data
chroot "$APP" /etc/rc.local start
chroot "$APP" /bin/bash -c 'ps | grep pihole-FTL | grep -v grep'
cat "$DATA/pihole/var/log/app.log"
tail -n 40 "$DATA/pihole/var/log/FTL-stdout.log"
tail -n 40 "$DATA/pihole/var/log/FTL.log"
```

### Phase 3 -- Test DNS and UI

```sh
# DNS on port 53
nslookup example.com 127.0.0.1
```

From your PC, open `http://<NAS_IP>:8088/admin/`.

The gravity.db is pre-bundled (official v6 schema + initial blocklist), so blocking works without manual population.

### Phase 5 -- Rollback / uninstall

- In the NAS App Manager, stop/remove the Pi-hole app (like any other app).
- Or manually: `/etc/rc.local stop`
- Uninstall also cleans gravity.db, logs, runtime and config (see `scripts/pre-remove`). You can verify the cleanup logic without a NAS: `bash rbw/test/test-pre-remove.sh` (needs Linux user namespaces + busybox).
- Revert router DNS to previous resolver.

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

The RBW uses `resources/icons/icon-20.png`, `icon-50.png`, `icon-80.png` (declared in `package-extra.json`). For this project they are generated from the **official Pi-hole favicon** (`pi-hole/web`, `img/favicons/android-chrome-192x192.png`, git blob `74da2e5dd84f1e254235895d67e34675973e`) by `rbw/build/fetch-official-icons.py`:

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
