#!/bin/bash
# Rebuild NovaEngineFFI.xcframework directly (the Xcode script phase skips when it exists) with HOME=/Users/mikerenoir,
# so cargo's registry paths are /Users/mikerenoir/.cargo/... as in the store (registry is a symlink to ours: no downloads).
set -euo pipefail
WORK=$(cd "$(dirname "$0")" && pwd)
RUSTUP_HOME=${RUSTUP_HOME:-$HOME/.rustup}; CARGO_BIN=${CARGO_BIN:-$HOME/.cargo/bin}; ME=$HOME
export HOME=/Users/mikerenoir CI=true LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8
export DEVELOPER_DIR=/Applications/Xcode_26.2.app/Contents/Developer RUSTUP_HOME=$RUSTUP_HOME CARGO_NET_OFFLINE=true
export TELEGRAM_CACHE_NAMESPACE=Appstore SOURCE_DATE_EPOCH=1796143396 MACOSX_DEPLOYMENT_TARGET=10.13
export PATH="$WORK/tools/local/bin:$CARGO_BIN:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
unset CARGO_HOME
D=/Users/mikerenoir/build-Appstore/telegrammacos/core-xprojects/nova-engine
cd "$D"
sh "$D/nova-engine/build.sh" "$D/../../submodules/nova" "$D/build" "$D/../../third-party/widget-sandbox/packages/nova-engine"
A="$D/../../third-party/widget-sandbox/packages/nova-engine/NovaEngineFFI.xcframework/macos-arm64_x86_64/libnova_embed_ffi.a"
echo "mikerenoir paths: $(strings -a "$A" | grep -c /Users/mikerenoir/.cargo)  paths of this user: $(strings -a "$A" | grep -c "$ME/")"
