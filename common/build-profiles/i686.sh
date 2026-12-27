# 32-bit (multilib) side of WigNix x86_64: the same x86-64-v2 floor.
# -mincoming-stack-boundary=2: callers built for the old i386 ABI (Steam's
# 32-bit launcher, old games) keep a 4-byte aligned stack; without it the
# SSE code GCC emits stores to the stack with aligned moves and faults.
# LLVM-based compilers get nehalem, the same feature set under a 32-bit name.
XBPS_TARGET_CFLAGS="-march=x86-64-v2 -mtune=generic -mincoming-stack-boundary=2"
XBPS_TARGET_CXXFLAGS="$XBPS_TARGET_CFLAGS"
XBPS_TARGET_FFLAGS="$XBPS_TARGET_CFLAGS"
XBPS_TARGET_RUSTFLAGS="-C target-cpu=nehalem"
XBPS_TRIPLET="i686-pc-linux-gnu"
XBPS_RUST_TARGET="i686-unknown-linux-gnu"
XBPS_ZIG_TARGET="i386-linux-gnu"
XBPS_ZIG_CPU="nehalem"
XBPS_LDC_TARGET="i686-linux-gnu"
XBPS_LDC_DFLAGS="-mcpu=nehalem"
