# The ThinkPad X1 Nano Gen 1 (Tiger Lake). This tree is built natively on the
# X1 Nano itself, so every package is tuned for it and its build runs here.
XBPS_TARGET_CFLAGS="-march=tigerlake -mtune=tigerlake"
XBPS_TARGET_CXXFLAGS="$XBPS_TARGET_CFLAGS"
XBPS_TARGET_FFLAGS="$XBPS_TARGET_CFLAGS"
XBPS_TARGET_RUSTFLAGS="-C target-cpu=tigerlake"
XBPS_TRIPLET="x86_64-unknown-linux-gnu"
XBPS_RUST_TARGET="${XBPS_TRIPLET}"
XBPS_ZIG_TARGET="x86_64-linux-gnu"
XBPS_ZIG_CPU="tigerlake"
XBPS_LDC_TARGET="x86_64-linux-gnu"
XBPS_LDC_DFLAGS="-mcpu=tigerlake"
