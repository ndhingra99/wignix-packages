# 32-bit (multilib) side of the Ivy Bridge fork: same CPU floor as x86_64_ivy.
# -mincoming-stack-boundary=2: callers built for the old i386 ABI (Steam's
# 32-bit launcher, old games) keep a 4-byte aligned stack; without it the
# AVX code GCC emits for ivybridge stores to the stack with aligned moves
# and faults in them.
XBPS_TARGET_CFLAGS="-march=ivybridge -mtune=ivybridge -mincoming-stack-boundary=2"
XBPS_TARGET_CXXFLAGS="$XBPS_TARGET_CFLAGS"
XBPS_TARGET_FFLAGS="$XBPS_TARGET_CFLAGS"
XBPS_TARGET_RUSTFLAGS="-C target-cpu=ivybridge"
XBPS_TRIPLET="i686-pc-linux-gnu"
XBPS_RUST_TARGET="i686-unknown-linux-gnu"
XBPS_ZIG_TARGET="i386-linux-gnu"
XBPS_ZIG_CPU="ivybridge"
XBPS_LDC_TARGET="i686-linux-gnu"
XBPS_LDC_DFLAGS="-mcpu=ivybridge"
