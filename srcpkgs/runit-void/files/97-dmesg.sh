# vim: set ts=4 sw=4 et:
# WigNix: keep the kernel log of the last nine boots too. The newest earlier
# boot is dmesg.log.1; each file starts with the kernel version and boot time.

for n in 8 7 6 5 4 3 2 1; do
	[ -e /var/log/dmesg.log.$n ] && mv -f /var/log/dmesg.log.$n /var/log/dmesg.log.$((n + 1))
done
[ -e /var/log/dmesg.log ] && mv -f /var/log/dmesg.log /var/log/dmesg.log.1
{
	echo "# kernel $(uname -r), booted $(date -d "@$(( $(date +%s) - ${UPTIME:-$(cut -d. -f1 /proc/uptime)} ))" '+%F %T %Z' 2>/dev/null)"
	dmesg
} >/var/log/dmesg.log
if [ $(sysctl -n kernel.dmesg_restrict 2>/dev/null) -eq 1 ]; then
	chmod 0600 /var/log/dmesg.log*
else
	chmod 0644 /var/log/dmesg.log*
fi
