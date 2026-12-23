# Status / next work

## What is done
- Confirmed target: Seagate Personal Cloud, ARMv7 (Marvell Armada 370), glibc 2.15, initng, lighttpd present, no php/dnsmasq.
- Created a repo scaffold for a manual port: docs, build scaffold for FTL, install script, config templates, run/rollback scripts.

## What is required for a working "full Pi-hole with UI"
1. **Build pihole-FTL for glibc 2.15 (ARMv7 hard-float)**
   - Main blocker: toolchain/sysroot matching glibc 2.15.
   - Verify `GLIBC_` requirements <= 2.15.
2. **Provide php-cgi for the same target**
   - Needed for AdminLTE.
   - Must include required extensions (at least sqlite3/pdo_sqlite/json/session/ctype/filter).
3. **Bundle Pi-hole web + scripts**
   - Web: https://github.com/pi-hole/web
   - Scripts: https://github.com/pi-hole/pi-hole
   - Adapt paths/services for this NAS (no systemd, non-standard layout).
4. **On-device integration testing**
   - Run FTL on alternate DNS port first (e.g. 5353), then switch to 53.
   - Run admin UI on separate port (8088) to avoid NAS UI conflict.
   - Confirm gravity update and blocking.
5. **Boot persistence**
   - Wire initng service or install cron watchdog.

## Practical recommendation
Even with this repo, the most reliable setup is to run official Pi-hole on a supported device and point the Seagate/router DNS to it. This port is for experimentation on the NAS itself.
