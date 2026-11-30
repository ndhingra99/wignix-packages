# vim: set ts=4 sw=4 et:

# A disk image is smaller than the drive it is written to. On the first boot
# this grows the root partition to the end of the drive and the filesystem to
# the partition. It only acts when root is the last partition and space
# follows it; the marker keeps later boots from looking again.

_gr_done=/var/lib/wignix/growroot.done
if [ ! -e "$_gr_done" ]; then
    _gr_src=$(findmnt -n -o SOURCE /)
    _gr_part=${_gr_src##*/}
    _gr_ok=1
    if [ -b "$_gr_src" ] && [ -r "/sys/class/block/$_gr_part/partition" ]; then
        _gr_num=$(cat "/sys/class/block/$_gr_part/partition")
        _gr_disk=$(basename "$(readlink -f "/sys/class/block/$_gr_part/..")")
        _gr_start=$(cat "/sys/class/block/$_gr_part/start")
        _gr_free=$(( $(cat "/sys/class/block/$_gr_disk/size") - _gr_start - $(cat "/sys/class/block/$_gr_part/size") ))
        _gr_last=1
        for _gr_p in /sys/class/block/"$_gr_disk"/*/start; do
            [ "$(cat "$_gr_p")" -gt "$_gr_start" ] && _gr_last=0
        done
        if [ "$_gr_last" = 1 ] && [ "$_gr_free" -gt 2048 ]; then
            msg "Growing / to fill /dev/$_gr_disk..."
            echo ", +" | sfdisk --force --no-reread --no-tell-kernel \
                -N "$_gr_num" "/dev/$_gr_disk" >/dev/null 2>&1 &&
                partx -u -n "$_gr_num" "/dev/$_gr_disk" &&
                resize2fs "$_gr_src" >/dev/null 2>&1 || _gr_ok=0
        fi
    fi
    if [ "$_gr_ok" = 1 ]; then
        mkdir -p /var/lib/wignix && : > "$_gr_done"
    else
        msg_warn "Growing / failed, trying again on the next boot"
    fi
fi
unset _gr_done _gr_src _gr_part _gr_ok _gr_num _gr_disk _gr_start _gr_free _gr_last _gr_p
