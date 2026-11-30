# Cross build profile for a TRUE i586 / Pentium-MMX (P55C) arch.
# No CMOV, no SSE/SSE2 — only x87, MMX, TSC, CX8. Void has no remote i586
# repo, so `-a i586` builds the whole target closure from source (no prebuilt
# CMOV contamination). Uses the from-source cross-i586-pc-linux-gnu toolchain.

XBPS_TARGET_MACHINE="i586"
XBPS_TARGET_QEMU_MACHINE="i386"
XBPS_CROSS_TRIPLET="i586-pc-linux-gnu"
XBPS_CROSS_CFLAGS="-march=pentium-mmx -mtune=pentium-mmx"
XBPS_CROSS_CXXFLAGS="$XBPS_CROSS_CFLAGS"
XBPS_CROSS_FFLAGS="$XBPS_CROSS_CFLAGS"
XBPS_CROSS_RUSTFLAGS="--sysroot=${XBPS_CROSS_BASE}/usr"
XBPS_CROSS_RUST_TARGET="i586-unknown-linux-gnu"
XBPS_CROSS_ZIG_TARGET="i386-linux-gnu"
XBPS_CROSS_ZIG_CPU="pentium_mmx"
