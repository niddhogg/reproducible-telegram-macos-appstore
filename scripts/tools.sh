#!/bin/bash
# Build tools for the Telegram macOS rebuild, from source, into tools/local (no system changes).
# Versions and sha256 = Homebrew's current formulae (brew info --json=v2), 2026-12-08.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
T="$here/tools"; DL="$T/dl"; B="$T/build"; P="$T/local"
mkdir -p "$DL" "$B" "$P/bin"
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
export PATH="$P/bin:/usr/bin:/bin:/usr/sbin:/sbin:/usr/local/bin"

fetch() {  # url sha256
    f="$DL/$(basename "$1")"
    [ -f "$f" ] || curl -fsSL -o "$f" "$1"
    echo "$2  $f" | shasum -a 256 -c - >/dev/null || { rm -f "$f"; echo "CHECKSUM MISMATCH: $1 (deleted; run again)" >&2; exit 1; }
    echo "$f"
}
unpack() { rm -rf "$B/$2"; mkdir -p "$B/$2"; tar -xf "$1" -C "$B/$2" --strip-components 1; }

f=$(fetch https://www.nasm.us/pub/nasm/releasebuilds/3.02/nasm-3.02.tar.xz 87336eba53b4acfe917424ab5d500d2b0054d9f5148d35c2273ccf2cfb712f0d)
unpack "$f" nasm; (cd "$B/nasm" && ./configure -q --prefix="$P" && make -s -j8 nasm ndisasm && install -m755 nasm ndisasm "$P/bin/")

f=$(fetch https://www.tortall.net/projects/yasm/releases/yasm-1.3.0.tar.gz 3dce6601b495f5b3d45b59f7d2492a340ee7e84b5beca17e48f862502bd5603f)
unpack "$f" yasm; (cd "$B/yasm" && ./configure -q --prefix="$P" --disable-python && make -s -j8 && make -s install)

f=$(fetch https://distfiles.ariadne.space/pkgconf/pkgconf-3.0.11.tar.xz d0cd841bc8e55b9da888106c00dc256d05b7d1d8e5a46f4be4eb4c5125bd2dc4)
unpack "$f" pkgconf; (cd "$B/pkgconf" && ./configure -q --prefix="$P" && make -s -j8 && make -s install && ln -sf pkgconf "$P/bin/pkg-config")

f=$(fetch https://ftp.gnu.org/gnu/m4/m4-1.4.21.tar.xz f25c6ab51548a73a75558742fb031e0625d6485fe5f9155949d6486a2408ab66)
unpack "$f" m4; (cd "$B/m4" && ./configure -q --prefix="$P" && make -s -j8 && make -s install)

f=$(fetch https://ftp.gnu.org/gnu/autoconf/autoconf-2.73.tar.gz 259ddfa3bddc799cfb81489cc0f17dfdf1bd6d1505dda53c0f45ff60d6a4f9a7)
unpack "$f" autoconf; (cd "$B/autoconf" && ./configure -q --prefix="$P" && make -s -j8 && make -s install)

f=$(fetch https://ftp.gnu.org/gnu/libtool/libtool-2.6.2.tar.xz 2ef1067c16c97db930fd740cc9bc3d3ba9a583804ae5ac42cc3e8719e49e191e)
unpack "$f" libtool; (cd "$B/libtool" && ./configure -q --prefix="$P" --program-prefix=g && make -s -j8 && make -s install)

f=$(fetch https://ftp.gnu.org/gnu/automake/automake-1.20.tar.xz f6f34dad4cbe395715762b0710f7c511e39bd5cf777e6b95818ccbecf7714248)
unpack "$f" automake; (cd "$B/automake" && ./configure -q --prefix="$P" && make -s -j8 && make -s install)

f=$(fetch https://github.com/ninja-build/ninja/archive/refs/tags/v1.13.2.tar.gz 974d6b2f4eeefa25625d34da3cb36bdcebe7fbce40f4c16ac0835fd1c0cbae17)
unpack "$f" ninja; (cd "$B/ninja" && python3 configure.py --bootstrap >/dev/null && install -m755 ninja "$P/bin/")

f=$(fetch https://github.com/mesonbuild/meson/releases/download/1.12.1/meson-1.12.1.tar.gz ab0a6ca09f8ef70c564c8241fb5a23957886a0b53fb58412b5e07eaf07dba743)
unpack "$f" meson
# meson needs Python 3.10+; macOS's /usr/bin/python3 is 3.9. Take the newest python3.1x found (ours: 3.14.6).
PY=""; for v in 3.14 3.13 3.12 3.11 3.10; do for d in /usr/local/bin /opt/homebrew/bin; do [ -x "$d/python$v" ] && { PY="$d/python$v"; break 2; }; done; done
[ -n "$PY" ] || { echo "meson needs Python 3.10 or newer (python3.1x in /usr/local/bin or /opt/homebrew/bin)"; exit 1; }
printf '#!/bin/sh\nexec %s "%s/meson.py" "$@"\n' "$PY" "$B/meson" > "$P/bin/meson"; chmod +x "$P/bin/meson"

# nasm 2.16.03 for dav1d's x86 assembly (oldlibs.sh with NASM_DIR=tools/nasm-2.16.03/bin); the 3.02 above is for the rest
f=$(fetch https://www.nasm.us/pub/nasm/releasebuilds/2.16.03/nasm-2.16.03.tar.xz 1412a1c760bbd05db026b6c0d1657affd6631cd0a63cddb6f73cc6d4aa616148)
unpack "$f" nasm-2.16.03; (cd "$B/nasm-2.16.03" && ./configure -q --prefix="$T/nasm-2.16.03" && make -s -j8 nasm ndisasm && mkdir -p "$T/nasm-2.16.03/bin" && install -m755 nasm ndisasm "$T/nasm-2.16.03/bin/")
# a php that does nothing, first on PATH: with a working php TDLib adds doc comments to td_api.h (the shipped binaries are
# consistent with a build without php), and a broken Homebrew php in /usr/local/bin would fail the build
printf '#!/bin/sh\n# stand-in: no php (TDLib would add doc comments to td_api.h with one)\nexit 0\n' > "$P/bin/php"
chmod +x "$P/bin/php"
# Xcode 15's script phases drop /usr/local/bin: the C frameworks need cmake on this PATH
CMAKE=$(command -v cmake || ls /opt/homebrew/bin/cmake 2>/dev/null) || { echo "install cmake (ours: Homebrew's 4.3.4)" >&2; exit 1; }
[ -e "$P/bin/cmake" ] || ln -s "$CMAKE" "$P/bin/cmake"
for t in nasm yasm pkg-config autoconf glibtool automake ninja meson; do printf '%-11s %s\n' "$t" "$("$P/bin/$t" --version 2>&1 | head -1)"; done
echo TOOLS-DONE
