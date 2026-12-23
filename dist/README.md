Place build artifacts here (not committed):

- `pihole-FTL` (ARMv7, glibc <= 2.15)
- `php-cgi` (ARMv7, glibc <= 2.15)
- `php.ini` (and any needed extensions/modules)
- `adminlte/` (Pi-hole web UI files)
- `pihole-scripts/` (Pi-hole scripts, adapted as needed)

Verify binaries against the NAS target:

```bash
file pihole-FTL php-cgi
# on Linux with binutils:
readelf -V pihole-FTL | grep -o 'GLIBC_[0-9.]*' | sort -V | uniq
```
