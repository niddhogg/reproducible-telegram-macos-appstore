#!/bin/bash
# Source for the Telegram macOS 13.3.0 (283611) rebuild: telegram-macos 7dde3d61f1 with the PUBLIC telegram-ios core
# 30eae38cf9 in place of the pinned f58daae706, which is not on GitHub. Git config stays local to these clones.
set -euo pipefail
SRC=/Users/mikerenoir/src/telegrammacos
MAC=7dde3d61f186f17a62daf8cefd0a431f800992e8
CORE=30eae38cf988f4c560f4b9e5c9401ef0b0bc530d
VOIP=81d99b7344cfda2acc850d92d74f914f037e5bea
REWRITE=(-c url.https://github.com/.insteadOf=git@github.com: -c url.https://gitlab.com/.insteadOf=git@gitlab.com:)

mkdir -p /Users/mikerenoir/src
if [ ! -d "$SRC/.git" ]; then
    git clone -q https://github.com/TelegramMessenger/telegram-macos.git "$SRC"
fi
cd "$SRC"
git checkout -q "$MAC"
git submodule init
git config submodule.submodules/telegram-ios.url https://github.com/TelegramMessenger/Telegram-iOS.git
for p in $(git config --file .gitmodules --get-regexp 'submodule\..*\.path' | awk '{print $2}'); do
    [ "$p" = submodules/telegram-ios ] && continue
    echo "== $p"
    git "${REWRITE[@]}" submodule update --init --recursive -- "$p"
done
echo "== submodules/telegram-ios (public $CORE instead of the pinned f58daae706)"
git "${REWRITE[@]}" submodule update --init -- submodules/telegram-ios || true
cd submodules/telegram-ios
git fetch -q origin "$CORE" 2>/dev/null || git fetch -q origin
git checkout -q "$CORE"
git "${REWRITE[@]}" submodule update --init --recursive
# The macOS TelegramVoip sources lived on their macos/master-sync branch and reached the public master only in
# 81d99b7344 (2026-11-27, "broadcasts outside tgcalls"); 13.3.0's tgcalls (ffc5088) needs them.
git cat-file -e "$VOIP" 2>/dev/null || git fetch -q origin "$VOIP"
git checkout "$VOIP" -- submodules/TelegramVoip/Sources/macOS/GroupCallBroadcastFetcher.swift \
    submodules/TelegramVoip/Sources/macOS/GroupCallBroadcastVideoOutput.swift \
    submodules/TelegramVoip/Sources/macOS/GroupCallContext.swift \
    submodules/TelegramVoip/Sources/macOS/OngoingCallVideoCapturer.swift
cd "$SRC"
echo "== status"
git log -1 --format='%h %s'
git -C submodules/telegram-ios log -1 --format='core %h %ci %s'
git submodule status --recursive | awk '{print $1, $2}' | head -80
du -sh "$SRC"
echo PREP-DONE
