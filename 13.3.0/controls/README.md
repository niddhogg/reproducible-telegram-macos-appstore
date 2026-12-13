# Controls: does the check catch one changed line?

A check that always says MATCH proves nothing. These controls change **one line** of Telegram's source, rebuild, and
check the real Mac App Store copy of Telegram 13.3.0 (283611) against a manifest of that changed build. The check must
say `NO MATCH` and name the code that differs.

The changed file is `HiddenChatsVisibility.swift`, which decides which chats are hidden, a privacy feature where a quiet
change would matter:

| Control | Change | Effect in the app | Result |
|---|---|---|---|
| baseline | none: the same file recompiled unchanged | none | `MATCH` (the setup itself changes nothing) |
| [backdoor](backdoor.patch) | `isVisible()` returns `true` | hidden chats show to anyone who opens the app | `NO MATCH`: `Contents/MacOS/Telegram`, both architectures |
| [subtle](subtle.patch) | one word: `?? false` becomes `?? true` in `allowsActivity()` | hidden chats may post notifications and activity | `NO MATCH`: `Contents/MacOS/Telegram`, both architectures |

In both changed builds every other file of the 350 passes as in the baseline; the only failure is the executable that
carries the change, for both architectures. The subtle one changes one word of source, yet it moves the code after it:
the `__TEXT` fields of the header change and most pages differ (crosscheck.sh: 4,449 of 5,220 pages on arm64). The check
compares every page, not sizes or symbol lists.

Full outputs: [expected-output/](expected-output): the check output of each control (`baseline.txt`, `backdoor.txt`,
`subtle.txt`) and, next to it, the `crosscheck.sh` output (`baseline-crosscheck.txt`, `backdoor-crosscheck.txt`,
`subtle-crosscheck.txt`).

## How they were made

1. Rebuild Telegram for Mac 13.3.0 from source so that it matches the Mac App Store copy (`MATCH`; the recipe is
   [../../README.md](../../README.md)).
2. Apply one patch to `packages/HiddenChats/Sources/HiddenChats/HiddenChatsVisibility.swift`, recompile that one file for
   arm64 and x86_64 with the exact compiler command of the archive build, and relink `Telegram`.
3. `reproducible-ipa manifest` of the changed app, then the check of the Mac App Store copy against it.

The baseline runs the same steps without a patch and must give `MATCH`; otherwise a `NO MATCH` of a control could come
from the rebuild itself rather than from the planted line.

Script: [scripts/controls.sh](../../scripts/controls.sh) `baseline|backdoor|subtle` (it restores the source file, both
objects and the prelinked module when it ends).
