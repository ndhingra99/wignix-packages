# Native build profile for a true i586 / Pentium-MMX arch.
# (Cross builds use common/cross-profiles/i586.sh; this is for completeness.)
XBPS_TARGET_CFLAGS="-march=pentium-mmx -mtune=pentium-mmx"
XBPS_TARGET_CXXFLAGS="$XBPS_TARGET_CFLAGS"
XBPS_TARGET_FFLAGS="$XBPS_TARGET_CFLAGS"
XBPS_TRIPLET="i586-pc-linux-gnu"
XBPS_RUST_TARGET="i586-unknown-linux-gnu"
XBPS_ZIG_TARGET="i386-linux-gnu"
XBPS_ZIG_CPU="pentium_mmx"
