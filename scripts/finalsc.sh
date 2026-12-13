#!/bin/bash
# Rebuild SharedCore from the current Postbox sources: batch-compile the changed files (-j10 partition, both archs),
# put them into the archive intermediates, re-prelink Postbox (+TGUIKit), relink SharedCore, compare with the store.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); cd "$here"
AI=/Users/mikerenoir/Library/Caches/TelegramCI/Appstore/DerivedData/Build/Intermediates.noindex/ArchiveIntermediates/Release/IntermediateBuildFilesPath
P=Postbox.build/Release/Postbox.build/Objects-normal
for f in MediaBoxContent MediaBoxEncryptionMigration MediaBox MediaBoxFileCipher; do
  ./onebatch.sh Postbox $f.swift 10 > /dev/null 2>&1; ARCH=x86_64 ./onebatch.sh Postbox $f.swift 10 > /dev/null 2>&1
  for a in arm64 x86_64; do s=dec/obj3/Postbox-j10; [ $a = x86_64 ] && s=dec/obj3/Postbox-j10-x86_64
    dst=$AI/$P/$a/$f.o; [ -e "$dst.orig" ] || cp -p "$dst" "$dst.orig"; cp "$s/$f.o" "$dst"; done
done
./prelink.sh Postbox TGUIKit 2>&1 | grep -v "^ld: warning" | grep prelinked
python3 relink2.py SharedCore "-x -S -T -D" --exports "$here/logs/sharedcore-exports" 2>&1 | grep -v "^ld: warning" | tail -2
./cmpbin.sh SharedCore Frameworks/SharedCore.framework/Versions/A/SharedCore
