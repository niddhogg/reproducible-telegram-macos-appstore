#!/bin/bash
# Relink every executable of the App Store build with relink2.py (CI Xcode path in the ast stabs, Telegram's strip flags,
# the link-flag order of Telegram's CI where our PIF generation came out different), then compare each with the store copy.
# usage: relink-appstore.sh [NAME ...]      (env STORE_APP = the Mac App Store copy, default x/ru.keepcoder.Telegram.pkg/Payload/Telegram.app)
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd); cd "$here"
export REPRO_STORE=${STORE_APP:-$here/x/ru.keepcoder.Telegram.pkg/Payload/Telegram.app}
X=XPCServices
rel() {   # NAME -> path inside Contents
  case $1 in
    Telegram) echo MacOS/Telegram;;
    SharedCore) echo Frameworks/SharedCore.framework/Versions/A/SharedCore;;
    TelegramShare) echo PlugIns/TelegramShare.appex/Contents/MacOS/TelegramShare;;
    *) echo "$X/$1.xpc/Contents/MacOS/$1";;
  esac
}
strip_of() {
  case $1 in
    SharedCore) echo "-x -S -T -D";;
    CallsMediaHelper) echo "-D -x -T";;
    *) echo "-D";;
  esac
}
FFLIBS='-lavformat -lavcodec -lavutil -lswresample -lvpx -lopus -ldav1d -lz -lbz2 -liconv'
FFFW='-framework CoreVideo -framework CoreMedia -framework VideoToolbox -framework AudioToolbox'
names=${*:-"Telegram TelegramShare ImageDecodeService LottieRenderService CodeHighlightService ModelPreviewService CallsMediaHelper WidgetService DocumentService DocumentFastService DocumentRecognitionService MediaDecodeService MediaDecodeStandbyService SharedCore"}
mkdir -p logs
failed=0
for n in $names; do
  extra=()
  case $n in
    # SwiftPM writes each target's -l/-framework groups in Swift Dictionary order (random per PIF generation);
    # these moves restore the order found in Telegram's binaries
    DocumentService|DocumentFastService|DocumentRecognitionService) extra=(--move '-lsqlite3|after|-framework IOSurface');;
    MediaDecodeService|MediaDecodeStandbyService) extra=(--move "$FFLIBS|before|$FFFW");;
    WidgetService) extra=(--move '-lz|before|-framework Cocoa');;
    SharedCore) extra=(--exports "$here/logs/sharedcore-exports");;
  esac
  if python3 relink2.py "$n" "$(strip_of $n)" ${extra[@]+"${extra[@]}"} > "logs/relink-$n.log" 2>&1; then
    echo "$(./cmpbin.sh "$n" "$(rel $n)")"
  else
    echo "$n: relink failed: $(tail -2 logs/relink-$n.log | tr '\n' ' ' | cut -c1-200)"; failed=1
    rm -f "final/bin/$n"   # assemble.sh must not pick up an older one
  fi
done
[ "$failed" = 0 ] || { echo "RELINK-INCOMPLETE: see logs/relink-*.log"; exit 1; }
