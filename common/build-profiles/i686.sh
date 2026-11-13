# 32-bit (multilib) side of the Sandy Bridge fork: same CPU floor as x86_64_sandy.
# -mincoming-stack-boundary=2: callers built for the old i386 ABI (Steam's
# 32-bit launcher, old games) keep a 4-byte aligned stack; without it the
# AVX code GCC emits for sandybridge stores to the stack with aligned moves
# and faults in them.
XBPS_TARGET_CFLAGS="-march=sandybridge -mtune=sandybridge -mincoming-stack-boundary=2"
XBPS_TARGET_CXXFLAGS="$XBPS_TARGET_CFLAGS"
XBPS_TARGET_FFLAGS="$XBPS_TARGET_CFLAGS"
XBPS_TARGET_RUSTFLAGS="-C target-cpu=sandybridge"
XBPS_TRIPLET="i686-pc-linux-gnu"
XBPS_RUST_TARGET="i686-unknown-linux-gnu"
XBPS_ZIG_TARGET="i386-linux-gnu"
XBPS_ZIG_CPU="sandybridge"
XBPS_LDC_TARGET="i686-linux-gnu"
XBPS_LDC_DFLAGS="-mcpu=sandybridge"
