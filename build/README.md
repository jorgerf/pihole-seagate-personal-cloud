# Build (WSL/Linux)

These scripts are meant to run on Linux (WSL2 Ubuntu recommended), not native Windows PowerShell.

## FTL

```bash
cd /mnt/c/Users/<you>/Documents/Proyecto\ predeterminado/pihole-seagate-personal-cloud
bash ./build/build-ftl-armv7-glibc215.sh
```

### Critical: glibc 2.15 compatibility

The Seagate Personal Cloud uses **glibc 2.15**. A modern cross-compiler will usually produce binaries requiring a newer glibc, which will fail on the NAS with errors like:

```
/lib/libc.so.6: version `GLIBC_2.28' not found
```

To avoid this, build with a toolchain/sysroot that targets glibc 2.15 (e.g. via crosstool-ng). After building, verify:

```bash
# on a system with the cross readelf
arm-linux-gnueabihf-readelf -V dist/pihole-FTL | grep -o 'GLIBC_[0-9.]*' | sort -V | uniq
```

All required GLIBC versions must be <= 2.15.

## PHP (needed for full UI)

Pi-hole Admin requires `php-cgi`. This repo does not build PHP automatically because matching glibc 2.15 on ARMv7 is toolchain-specific. You need to provide a compatible `php-cgi` binary (and php.ini/extensions) in `dist/`.

Options:
- Build PHP 7.x/8.x with the same glibc-2.15 sysroot (preferred for consistency)
- Reuse a known-compatible PHP build for armv7 glibc 2.15 (verify with `readelf -V`)

## Packaging

Once `dist/` contains the required artifacts, copy to the NAS:

```bash
scp -r dist install overlay scripts root@<NAS_IP>:/media/internal_1/pihole-port/
```
