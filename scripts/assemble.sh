#!/bin/bash
# Build final/Telegram.app = the archive app with the relinked binaries (final/bin), the regenerated Metadata.appintents,
# then compare with the store copy (macdiff.py).
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
A=/Users/mikerenoir/build-Appstore/telegrammacos.xcarchive/Products/Applications/Telegram.app
F=$here/final/Telegram.app
rm -rf "$F"; ditto "$A" "$F"
C=$F/Contents
# their App Store build does not embed the Sparkle delta helper (like Sparkle.framework, removed for APP_STORE)
rm -rf "$C/Helpers"
put() { [ -f "$here/final/bin/$1" ] && { cp "$here/final/bin/$1" "$C/$2"; echo "put $1 -> $2"; } || echo "skip $1 (not relinked)"; }
put Telegram MacOS/Telegram
put SharedCore Frameworks/SharedCore.framework/Versions/A/SharedCore
put TelegramShare PlugIns/TelegramShare.appex/Contents/MacOS/TelegramShare
for s in ImageDecodeService LottieRenderService; do put $s XPCServices/$s.xpc/Contents/MacOS/$s; put $s PlugIns/TelegramShare.appex/Contents/XPCServices/$s.xpc/Contents/MacOS/$s; done
for s in CallsMediaHelper CodeHighlightService DocumentFastService DocumentRecognitionService DocumentService MediaDecodeService MediaDecodeStandbyService ModelPreviewService WidgetService; do put $s XPCServices/$s.xpc/Contents/MacOS/$s; done
m=$(ls -d "$here"/final/appintents/*/Metadata.appintents 2>/dev/null | head -1 || true)
[ -n "$m" ] || { echo "no final/appintents/N/Metadata.appintents: run appintents.py (step 11) until it prints MATCH"; exit 1; }
rm -rf "$C/Resources/Metadata.appintents"; cp -R "$m" "$C/Resources/Metadata.appintents"; echo "put Metadata.appintents"
c="$here/final/actool/best/Assets.car"
if [ -f "$c" ]; then cp "$c" "$C/Resources/Assets.car"; echo "put Assets.car (actool rerun; random temp rendition names stay ours)"
else echo "kept the archive's Assets.car (no actool.py rerun; it differs from the store's by actool's random names either way)"; fi
python3 "$here/macdiff.py" "${STORE_APP:-$here/x/ru.keepcoder.Telegram.pkg/Payload/Telegram.app}" "$F" > "$here/cmp/final-macdiff.txt" 2>&1 || true
head -3 "$here/cmp/final-macdiff.txt"; grep -v "^CODE=\|^ONLY-STORE .*CodeResources\|^skip" "$here/cmp/final-macdiff.txt" | sed -n '4,60p' | cut -c1-220
