#!/sbin/itype
# initng service template for pihole-FTL (Seagate Personal Cloud)
# Install path on NAS: /etc/initng/pihole-ftl.i
# NOTE: initng syntax varies across firmware builds. Validate on your device
# and adjust as needed. If this does not load, use cron @reboot watchdog.

daemon service pihole-ftl {
    need = system/bootmisc;
    exec daemon = __PREFIX__/bin/start-ftl.sh;
    pid_file = __PREFIX__/var/run/pihole-FTL.pid;
    respawn;
}
