#!/bin/bash
# Step 7: ffmpeg's tx_float_neon.S with the literal pool in the order of Telegram's build.
#
# gas-preprocessor.pl writes the 20 literals of this file in Perl hash order, which is random per run, so every build of
# Telegram rolls its own order. This patches a copy of the script to take the order from GASPP_LITERAL_ORDER, assembles
# the file with the archive's flags, and replaces the member in the arm64 slice of libavutil.a (backup: *.before-order).
#
# usage: ./ffmpeg-order.sh /path/to/repo/13.3.0/patches/gas-preprocessor-literal-order.patch
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); cd "$here"
patchfile=${1:?usage: ffmpeg-order.sh PATH/TO/gas-preprocessor-literal-order.patch}
B=/Users/mikerenoir/build-Appstore/telegrammacos
LIB=$B/core-xprojects/ffmpeg/build/ffmpeg/lib/libavutil.a
# The order in Telegram's Mac App Store build 13.3.0 (283611), see 13.3.0/notes/ffmpeg-literal-order.md
ORDER=${ORDER:-'(512 - 4*7)|(32768*6 + 32768/2)|(8192 - 4*7)|(2048 - 4*7)|(32768 - 4*7)|(4096 - 4*7)|(8192*6 + 8192/2)|(64 - 4*7)|(1024 - 4*7)|(128 - 4*7)|(131072 - 4*7)|(131072*6 + 131072/2)|(16384*6 + 16384/2)|(2048*6 + 2048/2)|(16384 - 4*7)|(65536*6 + 65536/2)|(256 - 4*7)|(4096*6 + 4096/2)|(65536 - 4*7)|(32 - 4*7)'}
WANT=3b07dc16ef57a1f8a9727533f2072c25   # md5 of the object with this order

[ -f "$LIB" ] || { echo "no $LIB: run steps 3-6 first"; exit 1; }
mkdir -p tools/gaspp dec/ffmpeg
cp "$B/submodules/telegram-ios/submodules/ffmpeg/Sources/FFMpeg/gas-preprocessor.pl" tools/gaspp/gas-preprocessor-order.pl
patch -s tools/gaspp/gas-preprocessor-order.pl < "$patchfile"
chmod +x tools/gaspp/gas-preprocessor-order.pl

GASPP_LITERAL_ORDER="$ORDER" ./ffasm.sh "$here/dec/ffmpeg/tx_float_neon.o"

[ -e "$LIB.before-order" ] || cp -p "$LIB" "$LIB.before-order"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
lipo -thin arm64 "$LIB" -output "$T/libavutil-arm64.a"
cp dec/ffmpeg/tx_float_neon.o "$T/tx_float_neon.o"
got=$(md5 -q "$T/tx_float_neon.o")
[ "$got" = "$WANT" ] || { echo "the assembled tx_float_neon.o has md5 $got, expected $WANT: libavutil.a not changed"; exit 1; }
(cd "$T" && ar -r libavutil-arm64.a tx_float_neon.o)
lipo "$LIB" -replace arm64 "$T/libavutil-arm64.a" -output "$T/libavutil.a"
lipo -thin arm64 "$T/libavutil.a" -output "$T/check.a"
(cd "$T" && mkdir x && cd x && ar -x ../check.a tx_float_neon.o && cmp tx_float_neon.o ../tx_float_neon.o) || { echo "the new object did not get into libavutil.a"; exit 1; }
cp "$T/libavutil.a" "$LIB"
echo "tx_float_neon.o (arm64) in libavutil.a now has Telegram's literal order: md5 $got"
