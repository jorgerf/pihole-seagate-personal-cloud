# Status / next work

## What is done
- Confirmed target: Seagate Personal Cloud, ARMv7 (Marvell Armada 370), kernel 3.10.72, host glibc 2.15, initng.
- `.rbw` installs and runs under Rainbow (`RUNNING`), using `depends: ["com.ubuntu.trusty-lamp-1.0", "com.nasos.unicorn_api-7.0.0"]`.
  - Rainbow mounts an overlayfs rootfs (`trusty-lamp`, Ubuntu 14.04 / glibc 2.19), binds `<app>.data` on `/data`, and runs `/bin/sh -e /scripts/pre-install`, `/etc/rc.local start`, `/bin/bash -e /scripts/post-install` **inside a chroot**.
  - Official Pi-hole icon (from `pi-hole/web` favicon) applied to `resources/icons/icon-{20,50,80}.png`.
- Key breakthrough: official **`pihole-FTL-armv7` v6.9.1** is static-pie linked (no dynamic deps, no `GLIBC_*` requirements) and embeds its own CivetWeb web server + v6 API. Confirmed working on kernel 3.10.72: `chroot "$APP" /opt/pihole/bin/pihole-FTL --version` → `v6.9.1`, FTL starts cleanly.
- v0.2.0 served CivetWeb's 404 on `/admin/` because FTL v6 reads the static UI files from disk (`webserver.paths.webroot` = `/var/www/html`, `webhome` = `/admin/`).
- v0.2.1 fixes this by bundling the official **`pi-hole/web` v6.6.2** assets (SHA256-verified by `rbw/build/fetch-web.sh`) into `/var/www/html/admin` inside the chroot. No PHP or lighttpd is needed.
- Config at `/etc/pihole/pihole.toml` (DNS test port 5354, UI port 8088).

## Next work
1. Verify Admin UI loads at `http://<NAS>:8088/admin/` after installing v0.2.1.
2. Create/populate `gravity.db` (v6 schema) so ad blocking actually works; verify blocking on port 5354.
3. Switch `[dns] port` from 5354 to 53 and point router DNS to the NAS; verify persistence across app stop/start and reboot.
4. Optionally bundle an initial gravity blocklist in the `.rbw` or generate it on first install.

## Historical/alternative material
- `build/build-ftl-armv7-glibc215.sh`, `overlay/`, `install/install.sh` and older docs describe the initial v5 approach (PHP + lighttpd + cross-compiling against glibc 2.15). Kept for reference; no longer needed for the v6 packaged path.
