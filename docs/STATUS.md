# Status / next work

## What is done
- Confirmed target: Seagate Personal Cloud, ARMv7 (Marvell Armada 370), kernel 3.10.72, host glibc 2.15, initng.
- `.rbw` installs and runs under Rainbow (`RUNNING`), using `depends: ["com.ubuntu.trusty-lamp-1.0", "com.nasos.unicorn_api-7.0.0"]`.
  - Rainbow mounts an overlayfs rootfs (`trusty-lamp`, Ubuntu 14.04 / glibc 2.19), binds `<app>.data` on `/data`, and runs `/bin/sh -e /scripts/pre-install`, `/etc/rc.local start`, `/bin/bash -e /scripts/post-install` inside a chroot.
  - Official Pi-hole icon (from `pi-hole/web` favicon) applied to `resources/icons/icon-{20,50,80}.png`.
- Key breakthrough: official **`pihole-FTL-armv7` v6.9.1** is static-pie linked (no dynamic deps, no `GLIBC_*` requirements) and embeds its own CivetWeb web server + v6 API. Confirmed working on kernel 3.10.72: `chroot "$APP" /opt/pihole/bin/pihole-FTL --version` -> `v6.9.1`, FTL starts cleanly.
- v0.2.0 served CivetWeb's 404 on `/admin/` because FTL v6 reads the static UI files from disk (`webserver.paths.webroot` = `/var/www/html`, `webserver.paths.webhome` = `/admin/`).
- v0.2.1 fixes this by bundling the official **`pi-hole/web` v6.6.2** assets (SHA256-verified by `rbw/build/fetch-web.sh`) into `/var/www/html/admin` inside the chroot. No PHP or lighttpd is needed.
- v0.2.2 configures DNS on port 53 and the web UI on port 8088 (`webroot = /var/www/html`, `webhome = /admin/` under `[webserver.paths]`).
- v0.2.5 bundles a pre-built `gravity.db` (official Pi-hole v6 schema + initial blocklist of 6 ad domains) at `/opt/pihole/share/gravity.db`; `post-install` and `rc.local` copy it to `/data/pihole/etc/pihole/gravity.db` on first start.
- v0.2.5 seeds the `info` table (`updated`) in the pre-built `gravity.db`, so FTL stops logging `gravity_updated()` SQL errors every second.
- v0.2.5 also seeds `gravity_count` and `antigravity_count`, removing the remaining `gravityDB_count()` errors at startup.
- v0.2.6 ships `/etc/pihole/versions` with the bundled component versions, so the API stops logging `Failed to read /etc/pihole/versions` warnings.
- v0.2.7 makes `pre-remove` delete the whole `/data/pihole` and `/etc/pihole` trees (plus FTL runtime files in `/run`), and kills any FTL process left without a PID file. `rbw/test/test-pre-remove.sh` verifies the cleanup in a busybox chroot.

## Next work
(none; verify on device: UI at `http://<NAS>:8088/admin/`, DNS on port 53, blocklist via nslookup)

## Historical/alternative material
- `build/build-ftl-armv7-glibc215.sh`, `overlay/`, `install/install.sh` and older docs describe the initial v5 approach (PHP + lighttpd + cross-compiling against glibc 2.15). Kept for reference; no longer needed for the v6 packaged path.
