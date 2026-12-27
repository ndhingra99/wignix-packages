# WigNix x86_64: one package set for every x86_64 machine (ThinkPad W520,
# Mac Pro 6,1, ThinkPad X1 Nano), so the floor is what they all share:
# x86-64-v2 (SSE4.2, POPCNT, CX16; no AVX). The kernels are the exception:
# each machine's kernel is tuned for that machine in its own template.
XBPS_TARGET_CFLAGS="-march=x86-64-v2 -mtune=generic"
XBPS_TARGET_CXXFLAGS="$XBPS_TARGET_CFLAGS"
XBPS_TARGET_FFLAGS="$XBPS_TARGET_CFLAGS"
XBPS_TARGET_RUSTFLAGS="-C target-cpu=x86-64-v2"
XBPS_TRIPLET="x86_64-unknown-linux-gnu"
XBPS_RUST_TARGET="${XBPS_TRIPLET}"
XBPS_ZIG_TARGET="x86_64-linux-gnu"
XBPS_ZIG_CPU="x86_64_v2"
XBPS_LDC_TARGET="x86_64-linux-gnu"
XBPS_LDC_DFLAGS="-mcpu=x86-64-v2"
