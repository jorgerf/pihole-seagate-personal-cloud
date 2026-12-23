# AGENTS.md

Guidance for coding agents working in this repository.

## Project

Unofficial, experimental port of Pi-hole v6 to the Seagate Personal Cloud
(Marvell Armada 370, ARMv7). The deliverable is a Rainbow `.rbw` app package
(`com.jorgerf.pihole`) bundling the official static ARMv7 `pihole-FTL` binary
and the official Admin Web UI assets.

This is a packaging/adaptation layer, not a fork of Pi-hole. Upstream pins are
documented in `docs/UPSTREAM.md`.

## Target device

- Seagate Personal Cloud, Marvell Armada 370, `armv7l` (ARMv7 hard-float).
- Kernel 3.10.72; host userspace glibc 2.15, BusyBox, initng (no systemd).
- Rainbow runs the app in a chroot over the `trusty-lamp` rootfs (glibc 2.19).
- Available on the device: `bash`, `lighttpd`, `sqlite3`, `curl`, `wget`,
  `cron`, `netstat`, `nslookup` (no `dig`).
- Test NAS: `192.168.1.12`, root shell. App data lives under
  `/media/internal_1/rainbow/` (`pihole-<hash>` and `pihole-<hash>.data`).

Do not assume a standard Debian/Pi-hole layout: the device is EOL and runs
proprietary embedded Linux. If Rainbow behavior is not verified, say so
instead of inventing it.

## Repository layout

- `rbw/content/` - files extracted into the chroot (`/etc/rc.local`,
  `/etc/pihole/pihole.toml`, `/etc/pihole/versions`).
- `rbw/scripts/` - RBW lifecycle scripts (`post-install`, `pre-remove`).
- `rbw/build/` - `.rbw` builder, upstream fetchers, gravity schema and the
  pre-built `gravity.db`.
- `rbw/test/` - local tests (run from WSL/Linux).
- `docs/` - device, packaging and upstream notes.
- `build/work/` - cached upstream artifacts (gitignored).

Packaged files map to the chroot root: `rbw/content/etc/...` -> `/etc/...`.
Inside the chroot: `/data/pihole` is persistent app data, `/etc/pihole` holds
the FTL config, and `/opt/pihole` is the app installation.

## Build and test

Build only from WSL/Linux:

```bash
bash rbw/build/build-rbw.sh
```

Output: `pihole-seagate-personal-cloud-<version>-armv7.rbw` in the repo root.
Override with `OUT_DIR=/path bash rbw/build/build-rbw.sh`. `.rbw` files are
artifacts: never commit them.

Local test:

```bash
bash rbw/test/test-pre-remove.sh
```

It runs the real `pre-remove` in a minimal busybox chroot and asserts that no
data/config is left behind (needs Linux user namespaces and busybox).

On-device verification after installing through "My Apps":

```sh
netstat -lnptu 2>/dev/null | grep -E ':53 |:8088 '
ps | grep pihole-FTL | grep -v grep
nslookup doubleclick.net 127.0.0.1   # expected: 0.0.0.0
nslookup example.com 127.0.0.1       # expected: resolves normally
```

Web UI: `http://192.168.1.12:8088/admin/`.

## Commit conventions

Use [Conventional Commits](https://www.conventionalcommits.org/): `type`,
optional scope, short imperative subject. Use the body for *why* and relevant
details.

Types: `feat`, `fix`, `docs`, `build`, `chore`, `refactor`, `test`, `ci`.
Scopes used here: `rbw`, `install`, `ftl`, `web`, `gravity`, `api`,
`uninstall`, `icons`, `docs`, `repo`.

Examples:

```
feat(rbw): make installer self-contained
fix(gravity): seed gravity_count and antigravity_count
docs: add AGENTS.md with project conventions
```

Mark breaking changes with `!` (`feat(rbw)!: ...`) and a
`BREAKING CHANGE:` footer.

## Branches and releases

- `master` is the trunk; use short-lived branches for risky work.
- Bump the version in `rbw/package.json` and update docs/changelog when
  packaging.
- Tag tested releases `vX.Y.Z` and attach the `.rbw` to the GitHub release
  instead of committing it.

## Invariants

- `gravity.db` uses the official Pi-hole v6 schema: no hand-made tables or
  views. Seed every `info` row FTL reads (`updated`, `gravity_count`,
  `antigravity_count`, `version`, `gravity_restored`).
- DNS listens on port 53 and the web UI on 8088 (`[dns] port`,
  `[webserver] port` and `[webserver.paths]` in `pihole.toml`).
- FTL v6 does not embed the static web UI: the `pi-hole/web` assets must be in
  `/var/www/html/admin`.
- `pre-remove` must stop FTL and remove everything persistent (`/data/pihole`,
  `/etc/pihole`, FTL runtime files in `/run`).
- Do not commit `.rbw`, upstream tarballs, build caches, secrets, keys or
  private NAS configuration.
- Uninstalling deletes the blocklist, logs and config: back up before testing.

## Agent workflow

- Analyze before changing. For destructive or history-rewriting operations,
  explain the plan and ask first.
- Update code, docs, changelog and version together.
- Keep the repo path exactly `pihole-seagate-personal-cloud` (`seagate`, not
  `se-gate`); a typo creates a spurious directory.
- On Windows the shell is PowerShell and nested quoting in
  `wsl.exe -e bash -lc "..."` breaks. Write `.sh`/`.py` files with the file
  tools and run them instead.
