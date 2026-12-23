# Upstream sources (Pi-hole)

This project is **not a fork** of Pi-hole source code. It is a packaging/adaptation layer (scripts, configs, build scaffolding) for running Pi-hole components on Seagate Personal Cloud firmware.

## Why not a fork?

Pi-hole is split across multiple upstream repositories, each with its own versioning/release cycle:

- **FTL (DNS engine / API):** https://github.com/pi-hole/FTL
- **Web Admin UI (AdminLTE):** https://github.com/pi-hole/web
- **Core scripts (`pihole`, gravity, etc.):** https://github.com/pi-hole/pi-hole

A single fork would not represent the full system. This port needs to combine specific compatible versions of those components and add device-specific packaging (initng, RBW app package, glibc-2.15 build constraints).

## What this repo contains

- Original install/start/stop scripts and config templates for this NAS.
- Build scaffold to cross-compile FTL for ARMv7/glibc 2.15.
- RBW packaging skeleton for Seagate Personal Cloud app installation.

## What must come from upstream (or be built from upstream)

When building a working package, fetch/bundle these from upstream and record the exact versions/commits used:

| Component | Upstream | Recommended pinning |
|---|---|---|
| pihole-FTL | https://github.com/pi-hole/FTL | Pin to a release tag or commit SHA (set `FTL_REF` in `build/build-ftl-armv7-glibc215.sh`) |
| AdminLTE web UI | https://github.com/pi-hole/web | Pin to a release tag/commit matching the FTL/API version |
| Pi-hole scripts | https://github.com/pi-hole/pi-hole | Pin to a release tag/commit; expect manual adaptation for initng/BusyBox/paths |

## Version compatibility

FTL, web, and core scripts are version-coupled by Pi-hole releases. Use matching release tags (from the same Pi-hole release) to avoid API/UI mismatches. Document the exact tags/SHAs in the release notes when producing a build.

## Licenses

- This repository's original scripts/templates: see `LICENSE` (MIT).
- Pi-hole upstream components keep their upstream licenses (EUPL-1.2 for the Pi-hole repos). When you download/build/bundle upstream code or binaries, comply with those licenses and include the corresponding notices.
