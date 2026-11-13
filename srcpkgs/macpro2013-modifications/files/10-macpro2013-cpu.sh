# vim: set ts=4 sw=4 et:
# Mac Pro 6,1 CPU fixes, run every boot right after modules load.

[ -n "$IS_CONTAINER" ] && return 0

# The SMC leaves BD_PROCHOT (MSR 0x1FC bit 0) asserted when Linux boots,
# which pins the Xeon at its lowest frequency. Clear it on every core.
msg "Clearing BD_PROCHOT on all cores..."
[ -e /dev/cpu/0/msr ] || modprobe msr 2>/dev/null
for c in $(seq 0 $(( $(nproc) - 1 ))); do
    v=$(rdmsr -p$c 0x1FC 2>/dev/null) || continue
    wrmsr -p$c 0x1FC $(( 0x$v & ~1 ))
done

# The machine is a workstation on mains power: performance governor throughout.
msg "Setting the performance cpufreq governor..."
for g in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
    [ -w "$g" ] && echo performance > "$g"
done
