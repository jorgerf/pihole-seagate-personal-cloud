# Device notes: Seagate Personal Cloud

Captured from the target device.

## System

```
Linux PersonalCloud 3.10.72-svn18863 #1 Thu Jan 17 08:16:55 UTC 2019 armv7l GNU/Linux
```

## CPU

```
processor       : 0
model name      : ARMv7 Processor rev 1 (v7l)
Features        : swp half thumb fastmult vfp edsp vfpv3 vfpv3d16 tls idivt
CPU implementer : 0x56
CPU architecture: 7
CPU variant     : 0x1
CPU part        : 0x581
CPU revision    : 1
Hardware        : Marvell Armada 370 (Device Tree)
```

Notes:
- ARMv7 hard-float capable (vfpv3/vfpv3d16 present). Actual userspace ABI should be confirmed when building (likely `arm-linux-gnueabihf`).

## Userspace / libc

```
/bin/busybox: ELF 32-bit LSB executable, ARM, dynamically linked, for GNU/Linux 2.6.16, glibc
/lib/ld-linux.so.3 -> ld-2.15.so
/lib/libc-2.15.so
```

This is the main compatibility constraint: binaries must work with **glibc 2.15**.

## Storage layout

- Root/system: `/dev/md5` mounted on `/` (~1.5G), `/dev/md6` on `/rw` (~1G)
- Data volume: `/dev/mapper/vg-lv` mounted on `/media/internal_1` (large)

**Install location should be on the data volume** (e.g. `/media/internal_1/pihole`) with minimal changes to root.

## Existing services/tools

Present:
- `/usr/sbin/lighttpd`
- `/usr/bin/sqlite3`
- `/usr/bin/curl`, `/usr/bin/wget`
- `/bin/bash`
- `/usr/sbin/cron`, `/usr/sbin/crond`
- init system: `initng` (PID 1)

Missing / not found in PATH:
- `php` / `php-cgi`
- `dnsmasq`

## Port implications

- Pi-hole installer is not usable as-is.
- `pihole-FTL` must be built for ARMv7 + glibc 2.15 compatibility.
- Admin UI requires adding PHP-CGI.
- Service management must use `initng` (or a simple supervised script). 
- Must avoid breaking NAS DNS (port 53) and existing web UI.
