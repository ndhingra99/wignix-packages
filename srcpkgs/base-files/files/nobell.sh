# No bell on the virtual terminals.
[ "$TERM" = linux ] && setterm --blength 0 2>/dev/null
