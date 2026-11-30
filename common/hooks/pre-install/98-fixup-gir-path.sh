# This hook fixes the wrong install path of 'gir' files
# when cross building packages. It's a workaround and
# not a proper fix. Remove it once the root cause of the
# problem is fixed.

hook() {
	[ -z "$CROSS_BUILD" ] && return
	vmkdir usr/${XBPS_CROSS_TRIPLET}
	# Some packages (e.g. ffmpeg6-devel) leave a real usr/<triplet>/usr dir in
	# their destdir, which blocks the symlink ("cannot overwrite directory").
	# Clear it first. Safe: it's scoped to this package's own destdir, and any
	# package where this dir exists fails the bare `ln` today regardless.
	rm -rf "${PKGDESTDIR}/usr/${XBPS_CROSS_TRIPLET}/usr"
	ln -sf ".." "${PKGDESTDIR}/usr/${XBPS_CROSS_TRIPLET}/usr"
}
