#!/bin/bash
# Controls: rebuild Telegram for Mac 13.3.0 (App Store build) with ONE source line changed, make a manifest from that build
# and check the real Mac App Store copy against it. A control passes when the check says NO MATCH and names the code.
#   controls.sh baseline   recompile HiddenChatsVisibility.swift unchanged (must still MATCH: proves the setup is clean)
#   controls.sh backdoor   isVisible() always true: hidden chats show to anyone who opens the app
#   controls.sh subtle     one word, `?? false` -> `?? true`: hidden chats may post notifications and activity
# Patches: $CONTROLS (default ./controls; this repository keeps them in 13.3.0/controls). Works in final-control/ only; the source file, both objects and the prelinked module are restored on exit.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
P=$(cd "${CONTROLS:-$here/controls}" && pwd)   # a relative path counts from where you are
cd "$here"
v=${1:?usage: controls.sh baseline|backdoor|subtle}
unset REPRO_ARCHIVE_LOG REPRO_EPOCH REPRO_STORE REPRO_FINAL REPRO_EXTRA_LDFLAGS
VERIFY=${VERIFY:?set VERIFY=/path/to/reproducible-ipa}
SRC=/Users/mikerenoir/build-Appstore/telegrammacos/packages/HiddenChats/Sources/HiddenChats/HiddenChatsVisibility.swift
OBJ=/Users/mikerenoir/Library/Caches/TelegramCI/Appstore/DerivedData/Build/Intermediates.noindex/ArchiveIntermediates/Release/IntermediateBuildFilesPath/HiddenChats.build/Release/HiddenChats.build/Objects-normal
STORE=${STORE_APP:-$here/x/ru.keepcoder.Telegram.pkg/Payload/Telegram.app}
B=$here/controls/backup; W=$here/final-control/$v; mkdir -p "$B" "$W"
[ -f "$B/HiddenChatsVisibility.swift" ] || cp -p "$SRC" "$B/"
for a in arm64 x86_64; do [ -f "$B/HiddenChatsVisibility.$a.o" ] || cp -p "$OBJ/$a/HiddenChatsVisibility.o" "$B/HiddenChatsVisibility.$a.o"; done
restore() {
  cp -p "$B/HiddenChatsVisibility.swift" "$SRC"
  for a in arm64 x86_64; do cp -p "$B/HiddenChatsVisibility.$a.o" "$OBJ/$a/HiddenChatsVisibility.o"; done
  ./prelink.sh HiddenChats > /dev/null 2>&1 && echo "restored: source, objects, prelinked HiddenChats"
}
trap restore EXIT
case $v in
  baseline) ;;
  backdoor|subtle) patch -s "$SRC" < "$P/$v.patch"; echo "planted $P/$v.patch" ;;
  *) echo "unknown variant $v"; exit 2 ;;
esac
rm -f dec/obj2/HiddenChatsVisibility.o dec/obj2-x86_64/HiddenChatsVisibility.o "$W/control-$v-manifest.json" "$W/control-$v-check.txt"   # nothing from an earlier run
lipo -thin arm64 "$STORE/Contents/MacOS/Telegram" -output "$W/store-arm64"
ARCH=arm64 bash onefile2.sh HiddenChats HiddenChatsVisibility.swift "$W/store-arm64" > "$W/compile-arm64.log" 2>&1 || { echo "compile failed, see $W/compile-arm64.log"; exit 1; }
ARCH=x86_64 bash onefile2.sh HiddenChats HiddenChatsVisibility.swift "$W/store-arm64" > "$W/compile-x86_64.log" 2>&1 || { echo "compile failed, see $W/compile-x86_64.log"; exit 1; }
cp dec/obj2/HiddenChatsVisibility.o "$OBJ/arm64/HiddenChatsVisibility.o"
cp dec/obj2-x86_64/HiddenChatsVisibility.o "$OBJ/x86_64/HiddenChatsVisibility.o"
./prelink.sh HiddenChats 2>&1 | grep -v "^ld: warning" | tail -1
REPRO_FINAL="final-control/$v" python3 relink2.py Telegram -D > "$W/relink.log" 2>&1
rm -rf "$W/Telegram.app"; ditto final/Telegram.app "$W/Telegram.app"
cp "$W/bin/Telegram" "$W/Telegram.app/Contents/MacOS/Telegram"
APP="$W/Telegram.app" OUTNAME="control-$v" bash mac-manifest.sh "$VERIFY" "$W" || true   # NO MATCH exits 1; judged below
[ -f "$W/control-$v-check.txt" ] || { echo "CONTROL FAILED: no check output"; exit 1; }
verdict=$(sed -n '/^NO MATCH/,$p' "$W/control-$v-check.txt")
want="NO MATCH
  - Contents/MacOS/Telegram [arm64]: code differs
  - Contents/MacOS/Telegram [x86_64]: code differs"
if [ "$v" = baseline ]; then grep -q '^MATCH: ' "$W/control-$v-check.txt" && [ -z "$verdict" ] && ok=1 || ok=0
else [ "$verdict" = "$want" ] && ok=1 || ok=0; fi
[ "$ok" = 1 ] && echo "CONTROL PASSED ($v)" || { echo "CONTROL FAILED ($v): see $W/control-$v-check.txt"; exit 1; }
