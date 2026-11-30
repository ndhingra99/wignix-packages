# vim: set ts=4 sw=4 et:

# ThinkPad 770 audio: the ISA codec is not plug and play, so nothing loads
# its driver on its own. See /usr/lib/modprobe.d/snd-cs4236.conf.
modprobe -r snd_cs46xx 2>/dev/null || true
if ! [ -d /sys/module/snd_cs4236 ]; then
    msg "Loading ThinkPad 770 audio (snd-cs4236)..."
    modprobe snd-cs4236 2>/dev/null || true
fi
