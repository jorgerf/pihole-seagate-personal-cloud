# Install guide (manual / experimental)

This is a **manual** installation flow for Seagate Personal Cloud. It does NOT use the official Pi-hole installer.

## Prerequisites

On the NAS (confirmed):
- ARMv7, glibc 2.15, `bash`, `lighttpd`, `sqlite3`, `cron`
- SSH/root access

You must provide (built for this device):
- `pihole-FTL` binary (ARMv7, compatible with glibc 2.15)
- `php-cgi` binary (ARMv7, compatible with glibc 2.15) + required PHP extensions for Pi-hole Admin
- Pi-hole admin/web assets (AdminLTE) and Pi-hole scripts (from upstream)

## 1. Build artifacts (on WSL/Linux)

See `build/build-ftl-armv7-glibc215.sh` for the FTL cross-compile scaffold. Building PHP for glibc 2.15 is non-trivial; options:
- Build PHP with a glibc-2.15-compatible ARM toolchain/sysroot
- Use an older PHP version/build known to run on glibc 2.15
- (Advanced) static build where feasible

Place resulting binaries in `dist/`:

```
dist/
  pihole-FTL
  php-cgi
  php.ini
  adminlte/...
  pihole-scripts/...
```

## 2. Copy to NAS

From Windows/WSL (example):

```bash
scp -r dist install overlay scripts root@<NAS_IP>:/media/internal_1/pihole-port/
```

## 3. Run installer on NAS

```bash
ssh root@<NAS_IP>
cd /media/internal_1/pihole-port
bash install/install.sh
```

The installer should:
- create `/media/internal_1/pihole` (data + binaries)
- copy binaries/config
- set up lighttpd + php-cgi for the admin UI on a dedicated port (default `8088`)
- install an `initng` service for `pihole-FTL`
- configure gravity/adlists

## 4. Configure router DNS

Point your LAN DNS to the NAS IP **only after** confirming FTL is answering DNS locally:

```bash
dig @127.0.0.1 example.com
```

## 5. Rollback

- Stop FTL service
- Restore original lighttpd/DNS config from backup
- Repoint router DNS to previous resolver

See `scripts/rollback.sh`.

## Known limitations

- No automatic updates.
- Firmware updates may overwrite system files.
- The official Pi-hole installer and diagnostics (`pihole -r`, `pihole -up`) are not expected to work.
- This port targets a single device/firmware; treat as bespoke. 
