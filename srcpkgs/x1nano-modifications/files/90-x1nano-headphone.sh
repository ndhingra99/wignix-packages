# WigNix, ThinkPad X1 Nano Gen 1: the headphone jack hums with CPU load until
# pin 0x1d of the ALC287 codec is switched off. Run by runit at the end of
# stage 1, once udev has settled and the codec is configured (a udev rule on
# the codec's node ran too early, before the driver had finished with it).
for _i in 1 2 3 4 5 6 7 8 9 10; do
	[ -e /dev/snd/hwC0D0 ] && break
	sleep 0.5
done
if grep -qx 0x10ec0287 /sys/class/sound/hwC0D0/vendor_id 2>/dev/null; then
	hda-verb /dev/snd/hwC0D0 0x1d SET_PIN_WIDGET_CONTROL 0x0 >/dev/null 2>&1
fi
unset _i
