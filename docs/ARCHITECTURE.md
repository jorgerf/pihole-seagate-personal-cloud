# Architecture / porting plan

Goal: run Pi-hole (FTL + Admin UI) on Seagate Personal Cloud firmware (ARMv7, glibc 2.15, initng).

## Components

### 1) DNS / blocking engine: `pihole-FTL`
- Upstream: https://github.com/pi-hole/FTL
- Role: DNS server, blocking, API
- Port constraint: must run on glibc 2.15 (old). This likely requires cross-compiling against a matching sysroot.
- Runtime deps: libgcc/libstdc++ compatible with target; sqlite (can be bundled or system).

### 2) Web server: `lighttpd` (already present)
- Use existing `/usr/sbin/lighttpd` where possible.
- Run Pi-hole UI on a **separate port** (e.g. 8088) to avoid conflicting with NAS web UI.

### 3) PHP backend: `php-cgi` (missing)
- Required by Pi-hole AdminLTE.
- Needs extensions commonly used by Pi-hole: `sqlite3`, `pdo_sqlite`, `json`, `session`, `ctype`, `filter`, `intl` (depending on version), etc.
- Must be built for ARMv7 + glibc 2.15.

### 4) Pi-hole scripts + web assets
- Upstream: https://github.com/pi-hole/pi-hole (scripts) and https://github.com/pi-hole/web (AdminLTE)
- Scripts assume Debian paths (`/etc/pihole`, `/opt/pihole`, systemd). We will adapt via a small compatibility layer and config.

### 5) Init / service management: `initng`
- NAS uses initng (PID 1). We need an initng service definition for FTL (and optionally php-cgi/lighttpd instance).
- Fallback: a cron @reboot watchdog script.

## Filesystem layout (proposed)

To avoid filling root (`/` is small):

- `/media/internal_1/pihole/`
  - `bin/pihole-FTL`
  - `bin/php-cgi`
  - `etc/` (pihole config, dnsmasq/ftl config)
  - `www/admin/` (AdminLTE)
  - `pihole/` (scripts)
  - `var/log/`
  - `var/run/`

Symlinks/compat (only if safe):
- `/etc/pihole -> /media/internal_1/pihole/etc`

## DNS safety

- Confirm port 53 ownership before enabling FTL (`netstat`/`ss` equivalent; BusyBox `netstat`).
- Keep a rollback path: restore previous resolver and disable FTL service.
- During bring-up, run FTL on an alternate port (e.g. 5353) for testing, then switch to 53.

## Build strategy

Preferred: cross-compile on WSL2 Ubuntu x86_64.
- Use an ARMv7 glibc toolchain. For glibc 2.15 compatibility, an **old cross-toolchain** or a crosstool-ng sysroot matching glibc 2.15 is safest.
- Build FTL with `cmake` toolchain file.
- Verify with `readelf -V` / `readelf -n` and `strings` for GLIBC version requirements.

## What this repo provides

- Build scaffold scripts (to be run in WSL/Linux)
- Install script templates for the NAS
- initng/lighttpd config templates
- Documentation and safety checks

## Open work items

- Produce a reproducible glibc-2.15-compatible ARMv7 toolchain (crosstool-ng config)
- Build php-cgi for the same target
- Adapt Pi-hole scripts for BusyBox/initng paths
- Validate Admin UI end-to-end on the device
