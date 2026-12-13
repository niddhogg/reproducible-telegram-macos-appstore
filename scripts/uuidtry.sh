#!/bin/bash
# Relink one target (ARCH) into scratch with the Xcode path inside its -add_ast_path entries replaced by CANDIDATE; print UUID.
# usage: uuidtry.sh TARGET_BUILD_DIR_PART BINARY ARCH CANDIDATE_XCODE_PATH
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); part=$1; bin=$2; arch=$3; cand=$4
export DEVELOPER_DIR=/Applications/Xcode_26.2.app/Contents/Developer
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
c=$(python3 "$here/logcmd.py" "Ld " "/$part/" "Objects-normal/$arch/Binary/$bin normal $arch")
python3 - "$c" "$w" "$cand" > "$w/cmd.sh" <<'PY'
import re, shlex, sys, os
c, w, cand = sys.argv[1], sys.argv[2], sys.argv[3]
cd, cmd = c.split(' && ', 1)
a = shlex.split(cmd); out = []; i = 0; n = 0
while i < len(a):
    x = a[i]
    if x == '-o': out += ['-o', os.path.join(w, os.path.basename(a[i + 1]))]; i += 2; continue
    if x.startswith('@') and x.endswith('.resp'):
        t = open(x[1:]).read().replace('/Applications/Xcode_26.2.app', cand)
        n += 1; p = os.path.join(w, f'r{n}.resp'); open(p, 'w').write(t); out.append('@' + p); i += 1; continue
    if x.endswith('_dependency_info.dat'): out.append(os.path.join(w, 'dep.dat')); i += 1; continue
    if '-add_ast_path' == x: pass
    out.append(x); i += 1
# also replace Xcode path in direct -add_ast_path args (-Xlinker -add_ast_path -Xlinker PATH)
for k in range(len(out) - 2):
    if out[k] == '-add_ast_path' and out[k + 1] == '-Xlinker': out[k + 2] = out[k + 2].replace('/Applications/Xcode_26.2.app', cand)
print(cd + ' && ' + ' '.join(shlex.quote(x) for x in out))
PY
(eval "$(cat "$w/cmd.sh")") > "$w/ld.log" 2>&1 || { tail -5 "$w/ld.log"; exit 1; }
dwarfdump --uuid "$w/$bin" | awk '{print $2}'
