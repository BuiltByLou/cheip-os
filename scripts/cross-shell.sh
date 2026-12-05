#!/bin/sh
# Cross-compile the shell for the Lumia (armv7 musl, Cortex-A7 NEON) with the
# Skia renderer. Usage: cross-shell.sh SYSROOT OUT [strip]
set -e
SYSROOT=$(readlink -f "$1"); OUT=$(realpath -m "$2")
T=armv7-alpine-linux-musleabihf
# Our triple wins: cc-rs adds --target=arm-unknown-..., which clang can't
# match with the Alpine gcc install (no C++ headers)
for c in clang clang++; do
	o=/tmp/cc-armv7; [ $c = clang++ ] && o=/tmp/cxx-armv7
	cat > $o <<EOF
#!/bin/sh
for a do shift; case "\$a" in --target=*|-march=*|-mfpu=*) ;; *) set -- "\$@" "\$a" ;; esac; done
exec $c --target=$T --sysroot=$SYSROOT -mcpu=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=hard -fuse-ld=lld "\$@"
EOF
	chmod +x $o
done
export CC_armv7_unknown_linux_musleabihf=/tmp/cc-armv7
export CXX_armv7_unknown_linux_musleabihf=/tmp/cxx-armv7
export AR_armv7_unknown_linux_musleabihf=llvm-ar
export CARGO_TARGET_ARMV7_UNKNOWN_LINUX_MUSLEABIHF_LINKER=/tmp/cc-armv7
export RUSTFLAGS="-C target-feature=-crt-static -C target-cpu=cortex-a7 -C target-feature=+neon,+vfp4"
export CARGO_PROFILE_RELEASE_STRIP=false
export PKG_CONFIG_ALLOW_CROSS=1 PKG_CONFIG_SYSROOT_DIR=$SYSROOT
export PKG_CONFIG_LIBDIR=$SYSROOT/usr/lib/pkgconfig:$SYSROOT/usr/share/pkgconfig
# skia-bindings: the wrappers already carry target and sysroot
export SDKTARGETSYSROOT=$SYSROOT
export BINDGEN_EXTRA_CLANG_ARGS="--target=$T --sysroot=$SYSROOT"
cd "$(dirname "$0")/../shell"
cargo build --release --target armv7-unknown-linux-musleabihf --no-default-features --features device-skia --bin cheip-shell
B=target/armv7-unknown-linux-musleabihf/release/cheip-shell
cp $B "$OUT"
[ "${3:-}" = strip ] && llvm-strip "$OUT"
file "$OUT"
