#!/bin/bash
# Compile the batch-mode frontend job that contains FILE, for a given -j (CPU count), like the archive does (arm64).
# usage: onebatch.sh MODULE File.swift J [--all]     (prints the batch, then objcmp of FILE's object)
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
mod="$1"; file="$2"; j="$3"; shift 3 || true
arch=${ARCH:-arm64}; sfx=""; [ "$arch" = arm64 ] || sfx="-$arch"
export DEVELOPER_DIR=/Applications/Xcode_26.2.app/Contents/Developer SOURCE_DATE_EPOCH=1796143396
out="$here/dec/obj3/$mod-j$j$sfx"; mkdir -p "$out"
args="$here/dec/$mod-$arch.batch.args"
[ -s "$args" ] || grep -m1 "builtin-SwiftDriver -- .*-module-name $mod .*$arch-apple" "$here/logs/xcodebuild.log.archive" | sed 's/.*builtin-SwiftDriver -- //; s/ -incremental//' > "$args"
jobs="$here/dec/$mod-$arch-j$j.jobs"
if [ ! -s "$jobs" ]; then
    a=$(sed "s/ -j[0-9][0-9]* / -j$j /" "$args")
    (cd /Users/mikerenoir/build-Appstore/telegrammacos && HOME=/Users/mikerenoir eval "$a -###") > "$jobs" 2>&1
fi
line=$(grep -n -- "-primary-file [^ ]*/$file " "$jobs" | head -1 | cut -d: -f1)
[ -n "$line" ] || { echo "no job for $file"; exit 1; }
python3 - "$jobs" "$line" "$out" > "$out/job.cmd" <<'PY'
import shlex, sys, os
a = shlex.split(open(sys.argv[1]).read().splitlines()[int(sys.argv[2]) - 1]); keep = []; i = 0; prim = []
while i < len(a):
    x = a[i]
    if x == '-primary-file': prim.append(os.path.basename(a[i + 1]))
    if x == '-o': keep += ['-o', os.path.join(sys.argv[3], os.path.basename(a[i + 1]))]; i += 2; continue
    if x in ('-emit-dependencies-path', '-emit-reference-dependencies-path', '-serialize-diagnostics-path', '-index-store-path',
             '-emit-module-path', '-emit-module-doc-path', '-emit-module-source-info-path', '-emit-objc-header-path',
             '-emit-const-values-path', '-index-unit-output-path', '-supplementary-output-file-map'):
        i += 2; continue
    keep.append(x); i += 1
sys.stderr.write('batch: ' + ' '.join(prim) + '\n')
print(' '.join(shlex.quote(x) for x in keep))
PY
(cd /Users/mikerenoir/build-Appstore/telegrammacos && HOME=/Users/mikerenoir eval "$(cat "$out/job.cmd")")
[ "$arch" = arm64 ] && python3 "$here/objcmp.py" "${STORE:-$here/cmp/Telegram-store-arm64}" "$out/${file%.swift}.o" "$@" || echo "$out/${file%.swift}.o"
