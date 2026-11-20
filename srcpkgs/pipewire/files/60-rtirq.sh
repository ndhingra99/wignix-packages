# Interrupt threads for audio (the kernel runs with threadirqs): the sound
# card's above PipeWire's data thread (FIFO 88), the USB host controllers'
# (USB audio) just below it, every other device's at the kernel default of 50.
# Runs after udev has loaded the drivers.
(
	for c in /proc/[0-9]*/comm; do
		read -r n < "$c" 2>/dev/null || continue
		case "$n" in
		irq/*) ;;
		*) continue ;;
		esac
		d=${n#irq/*-}
		d=${d#s-}
		case "$d" in
		snd_*) p=90 ;;
		[uoex]hci_*) p=85 ;;
		*) continue ;;
		esac
		t=${c#/proc/}
		chrt -f -p "$p" "${t%/comm}" >/dev/null 2>&1
	done
)
