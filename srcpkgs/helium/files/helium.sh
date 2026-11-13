#!/bin/sh
export CHROME_WRAPPER=/usr/lib/helium/helium
export CHROME_DESKTOP=helium.desktop
export CHROME_VERSION_EXTRA=void

flags=
for f in /etc/helium/flags.d/*.conf; do
	[ -r "$f" ] && flags="$flags $(sed -e '/^#/d' "$f")"
done

exec /usr/lib/helium/helium $flags "$@"
